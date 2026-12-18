#!/bin/sh
# Minimum automated checks from AGENTS.md: build, unit tests, import boundaries.
set -eu

cd "$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"

swift build
sh scripts/test.sh

fail=0

if grep -rn "^import Photos$" Sources >/dev/null 2>&1; then
  echo "check: direct Photos import is not allowed:" >&2
  grep -rn "^import Photos$" Sources >&2
  fail=1
fi

icc="$(grep -rln "^import ImageCaptureCore" Sources || true)"
if [ "$icc" != "Sources/Offload/DeviceSource.swift" ]; then
  echo "check: ImageCaptureCore must be imported only in Sources/Offload/DeviceSource.swift; found: ${icc:-none}" >&2
  fail=1
fi

kit_imports="$(grep -rn "^import " Sources/OffloadKit | grep -v ":import Foundation$" || true)"
if [ -n "$kit_imports" ]; then
  echo "check: OffloadKit must import Foundation only; found:" >&2
  echo "$kit_imports" >&2
  fail=1
fi

# Token boundary checks. The design pilot scopes tokens to the shell
# (DesignKit + WizardShell); the 5 step screens keep their current look and
# are intentionally outside these greps.
palette_use="$(grep -rn "Palette\." Sources/Offload --include='*.swift' \
  | grep -v "DesignKit/Tokens.swift" || true)"
if [ -n "$palette_use" ]; then
  echo "check: Palette. must be read only in Sources/Offload/DesignKit/Tokens.swift; found:" >&2
  echo "$palette_use" >&2
  fail=1
fi

shell_sources="$(find Sources/Offload/DesignKit -name '*.swift' ! -name 'Tokens.swift' -print) Sources/Offload/WizardShell.swift"
for pattern in '0x[0-9A-Fa-f]{6}' 'Color(red' '\.font\(' 'systemName:' \
               'cornerRadius: *[0-9]' '\.cornerRadius\([0-9]' 'duration: *[0-9]'; do
  raw_style="$(grep -rEn "$pattern" $shell_sources 2>/dev/null || true)"
  if [ -n "$raw_style" ]; then
    echo "check: raw style value ($pattern) outside DesignKit/Tokens.swift:" >&2
    echo "$raw_style" >&2
    fail=1
  fi
done

[ "$fail" -eq 0 ] || exit 1
echo "check: build, tests, import boundaries, and token checks OK"
