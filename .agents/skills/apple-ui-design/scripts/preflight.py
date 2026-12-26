#!/usr/bin/env python3
"""Inspect an app, archive or source tree locally without changing it. Python 3.9+."""
import argparse
import json
import os
from pathlib import Path
import plistlib
import subprocess
import sys

FIELDS = ("CFBundleIdentifier", "CFBundleShortVersionString", "CFBundleVersion",
          "CFBundleExecutable", "CFBundlePackageType")
PRIVACY = {"NSPrivacyTracking": bool, "NSPrivacyTrackingDomains": list,
           "NSPrivacyCollectedDataTypes": list, "NSPrivacyAccessedAPITypes": list}
DEVICE_FAMILY = {"ios": 1, "ipad": 2, "watch": 4}
WATCH_FLAGS = ("WKApplication", "WKWatchKitApp")


def app_directories(folder):
    if folder.is_dir() and not folder.is_symlink():
        for path in sorted(folder.glob("*.app")):
            if path.is_dir() and not path.is_symlink():
                yield path


def probe_info(app):
    """Read discovery cues without validating an unrelated host as a watch app."""
    info = app / "Info.plist"
    if info.is_symlink() or not info.is_file():
        return {}
    try:
        data = plistlib.loads(info.read_bytes())
        return data if isinstance(data, dict) else {}
    except Exception:
        return {}


def is_watch_app(info):
    platforms = info.get("CFBundleSupportedPlatforms")
    families = info.get("UIDeviceFamily")
    if isinstance(platforms, list) and platforms:
        return "WatchOS" in platforms or "WatchSimulator" in platforms
    if isinstance(families, list) and families:
        return any(type(item) is int and item == 4 for item in families)
    return any(info.get(key) is True for key in WATCH_FLAGS)


def watch_candidates(apps):
    """Select watch bundles embedded in companion or wrapper apps, or standalone."""
    for app in apps:
        host = probe_info(app)
        children = [*app_directories(app / "Watch"), *app_directories(app)]
        if children:
            for child in children:
                if is_watch_app(probe_info(child)):
                    yield child, host
        elif is_watch_app(host):
            yield app, None


def nonblank(value):
    return isinstance(value, str) and bool(value.strip())


def string_list(value):
    return isinstance(value, list) and bool(value) and all(map(nonblank, value))


def manifest_errors(data):
    """Check declared structure. Apple reason codes and actual use need human review."""
    for key, kind in PRIVACY.items():
        if key in data and not isinstance(data[key], kind):
            yield f"{key} must be a {kind.__name__}."

    domains = data.get("NSPrivacyTrackingDomains", [])
    if isinstance(domains, list):
        if any(not nonblank(domain) for domain in domains):
            yield "Each NSPrivacyTrackingDomains entry must be a nonempty string."
        if data.get("NSPrivacyTracking") is True and not domains:
            yield "Declare NSPrivacyTrackingDomains for tracking."

    rules = {
        "NSPrivacyCollectedDataTypes": {
            "NSPrivacyCollectedDataType": nonblank,
            "NSPrivacyCollectedDataTypeLinked": lambda value: isinstance(value, bool),
            "NSPrivacyCollectedDataTypeTracking": lambda value: isinstance(value, bool),
            "NSPrivacyCollectedDataTypePurposes": string_list,
        },
        "NSPrivacyAccessedAPITypes": {
            "NSPrivacyAccessedAPIType": nonblank,
            "NSPrivacyAccessedAPITypeReasons": string_list,
        },
    }
    for key, fields in rules.items():
        entries = data.get(key)
        if not isinstance(entries, list):
            continue
        for index, entry in enumerate(entries):
            if not isinstance(entry, dict):
                yield f"{key}[{index}] must be a dictionary."
                continue
            for field, valid in fields.items():
                if not valid(entry.get(field)):
                    yield f"Missing or invalid {key}[{index}].{field}."


def scan(root, platform):
    issues = []
    coverage = {"apps": 0, "manifests": 0, "plists": 0, "entitlements": 0,
                "signed_entitlements": 0}
    built = root.suffix in (".app", ".xcarchive")
    base = root / "Products/Applications" if root.suffix == ".xcarchive" else root
    main_plists = set()

    def flag(level, path, rule, message):
        issues.append(dict(level=level, path=str(path.relative_to(root)), check=rule, detail=message))

    def read(path, severity):
        if path.is_symlink():
            flag("unknown", path, "plist", "Skipped a symbolic link. Inspect the resolved file.")
            return None
        try:
            raw = path.read_bytes()
        except FileNotFoundError:
            flag(severity, path, "plist", "Missing property list. Inspect the build output.")
            return None
        except OSError:
            flag("unknown", path, "plist", "Could not read the property list.")
            return None
        try:
            data = plistlib.loads(raw)
            if not isinstance(data, dict):
                raise ValueError()
            return data
        except Exception:
            flag(severity, path, "plist", "Expected a valid property list dictionary.")
            return None

    def entitlement(data, path, signed):
        if platform == "mac" and data.get("com.apple.security.app-sandbox") is not True:
            flag("block" if signed else "review", path, "2.4.5", "Confirm App Sandbox in the signed Mac App Store app.")
        if any(data.get(k) for k in ("get-task-allow", "com.apple.security.get-task-allow")):
            flag("review", path, "signing", "Debug entitlement detected. Check the final distribution export.")

    def inspect_signature(app):
        if sys.platform != "darwin":
            flag("unknown", app, "signing", "Inspect actual entitlements on macOS.")
            return
        try:
            result = subprocess.run(["/usr/bin/codesign", "-d", "--entitlements", ":-", str(app)],
                                    capture_output=True, check=True, timeout=20)
            ent = plistlib.loads(result.stdout)
            if not isinstance(ent, dict):
                raise ValueError()
        except Exception:
            flag("unknown", app, "signing", "Could not read entitlements. Inspect the signed export in Xcode.")
            return
        coverage["signed_entitlements"] += 1
        entitlement(ent, app, True)

    def inspect_info(info, severity):
        coverage["plists"] += 1
        data = read(info, severity)
        if data is None:
            return None
        for key, val in data.items():
            if key.endswith("UsageDescription") and isinstance(val, str) and not val.strip():
                flag("review", info, "5.1.1", "Check localized purpose string for " + key)
        ats = data.get("NSAppTransportSecurity")
        if isinstance(ats, dict) and ats.get("NSAllowsArbitraryLoads") is True:
            flag("review", info, "transport", "Verify effective exceptions and review justification.")
        return data

    def inspect_metadata(info, data, mac):
        for key in FIELDS:
            val = data.get(key)
            if not nonblank(val) or "$(" in val or "${" in val:
                flag("block", info, "metadata", "Resolve " + key + " in Release settings.")
            elif key == "CFBundlePackageType" and val != "APPL":
                flag("block", info, "metadata", "Set CFBundlePackageType to APPL for the main app.")
            elif key == "CFBundleExecutable":
                binary = info.parent / ("MacOS" if mac else ".") / val
                try:
                    if Path(val).name != val or not binary.is_file() or not binary.stat().st_size:
                        flag("block", info, "executable", "Missing or empty executable. Check the archive.")
                except OSError:
                    flag("unknown", info, "executable", "Could not inspect the executable.")

    def inspect_watch(info, data, parent):
        platforms = data.get("CFBundleSupportedPlatforms")
        if not isinstance(platforms, list) or "WatchOS" not in platforms:
            flag("review", info, "target", "Confirm WatchOS in CFBundleSupportedPlatforms for a device build.")
        if sum(data.get(key) is True for key in WATCH_FLAGS) != 1:
            flag("review", info, "watch", "Check WKApplication or WKWatchKitApp for this target type.")
        if "WKCompanionAppBundleIdentifier" in data:
            companion = data["WKCompanionAppBundleIdentifier"]
            if not nonblank(companion):
                flag("review", info, "companion", "Check WKCompanionAppBundleIdentifier.")
            elif parent is not None:
                host_id = parent.get("CFBundleIdentifier")
                if not nonblank(host_id):
                    flag("unknown", info, "companion", "Cannot verify the companion identifier against the container.")
                elif companion != host_id:
                    flag("review", info, "companion", "Companion identifier differs from the containing app.")
            else:
                flag("unknown", info, "companion", "Compare the declared companion identifier with the iPhone build.")

    def bundle(app, parent=None):
        coverage["apps"] += 1
        mac = (app / "Contents/Info.plist").is_file()
        info = app / ("Contents/Info.plist" if mac else "Info.plist")
        main_plists.add(info)
        data = inspect_info(info, "block")
        if data is not None:
            inspect_metadata(info, data, mac)
        if mac != (platform == "mac"):
            flag("unknown", app, "target", "Bundle layout disagrees with platform. Check target.")
            return
        if data is not None and platform in DEVICE_FAMILY:
            families = data.get("UIDeviceFamily")
            if not isinstance(families, list) or not any(
                type(item) is int and item == DEVICE_FAMILY[platform] for item in families
            ):
                flag("review", info, "devices", "Compare UIDeviceFamily with the requested device.")
        if data is not None and platform == "watch":
            inspect_watch(info, data, parent)
        inspect_signature(app)

    apps = []
    if root.suffix == ".app":
        apps.append(root)
    elif root.suffix == ".xcarchive":
        apps.extend(app_directories(base))
    if platform == "watch" and built:
        if root.suffix == ".xcarchive":
            apps.extend(app_directories(base / "Watch"))
        candidates = list(watch_candidates(apps))
        if len(candidates) == 1:
            base, parent = candidates[0]
            bundle(base, parent)
        else:
            detail = ("Multiple watch apps found. Provide the intended watch .app." if candidates else
                      "No identifiable watch target. Provide the watch .app and verify its Info.plist.")
            flag("unknown", root, "target", detail)
            base = None
    else:
        for app in apps:
            bundle(app)
    if not coverage["apps"] and base is not None:
        flag("unknown", root, "build", "No main app inspected. Provide a built .app or .xcarchive.")

    def error(exc):
        flag("unknown", root, "scope", "Some files could not be listed.")

    folders = os.walk(base, onerror=error) if base is not None else ()
    for folder, dirs, files in folders:
        dirs[:] = sorted(d for d in dirs if d not in (".git", "node_modules", ".build", "DerivedData"))
        for name in sorted(files):
            p = Path(folder) / name
            if name == "PrivacyInfo.xcprivacy":
                coverage["manifests"] += 1
                severity = "block" if built else "review"
                data = read(p, severity)
                if data is not None:
                    for message in manifest_errors(data):
                        flag(severity, p, "privacy", message)
                    if data.get("NSPrivacyTracking") is True:
                        flag("review", p, "5.1.2", "Verify tracking domains, disclosures and consent before tracking.")
            elif name == "Info.plist" and p not in main_plists:
                inspect_info(p, "review")
            elif not built and name.endswith(".entitlements"):
                coverage["entitlements"] += 1
                data = read(p, "review")
                if data is not None:
                    entitlement(data, p, False)
    if base is not None and not coverage["manifests"]:
        flag("review", root, "privacy", "No manifest seen. Check required reason APIs and listed SDKs for applicability.")
    return dict(platform=platform, coverage=coverage, findings=issues,
                result="BLOCKED" if any(i["level"] == "block" for i in issues) else "MANUAL REVIEW REQUIRED")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", type=Path)
    parser.add_argument("--platform", required=True, choices=["ios", "ipad", "mac", "watch"])
    args = parser.parse_args()
    path = args.path.resolve()
    if not path.is_dir():
        parser.error("Expected a directory, .app or .xcarchive. Export compressed packages first.")
    report = scan(path, args.platform)
    print(json.dumps(report, indent=2))
    return int(report["result"] == "BLOCKED")


if __name__ == "__main__":
    sys.exit(main())
