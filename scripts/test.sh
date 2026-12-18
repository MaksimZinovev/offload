#!/bin/sh
# Run the test suite. On a CommandLineTools-only toolchain SwiftPM passes the
# Developer/Frameworks dir as -I, but Testing.framework is a framework module:
# the compiler needs -F and the test runner needs rpaths to the framework and
# its interop dylib (lib_TestingInterop.dylib). Full Xcode finds it without
# the flags, so plain `swift test` runs there.
set -eu

cd "$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"

DEV_DIR="$(xcode-select -p)"
FW="$DEV_DIR/Library/Developer/Frameworks"
UL="$DEV_DIR/Library/Developer/usr/lib"

if [ -d "$FW/Testing.framework" ]; then
  exec swift test \
    -Xswiftc -F -Xswiftc "$FW" \
    -Xlinker -F -Xlinker "$FW" \
    -Xlinker -rpath -Xlinker "$FW" \
    -Xlinker -rpath -Xlinker "$UL" \
    "$@"
fi

exec swift test "$@"
