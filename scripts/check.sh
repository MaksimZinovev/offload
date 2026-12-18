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

kit_imports="$(grep -n "^import " Sources/OffloadKit/OffloadKit.swift | grep -v ":import Foundation$" || true)"
if [ -n "$kit_imports" ]; then
  echo "check: OffloadKit must import Foundation only; found:" >&2
  echo "$kit_imports" >&2
  fail=1
fi

[ "$fail" -eq 0 ] || exit 1
echo "check: build, tests, and import boundaries OK"
