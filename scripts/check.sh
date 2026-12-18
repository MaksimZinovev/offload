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
# (DesignKit + OffloadApp + WizardShell); the 5 step screens keep their
# current look and are intentionally outside the raw-style greps. The
# Palette. scan covers all of Sources/Offload (step screens included).
# Every required target is checked explicitly: a missing target, grep error,
# or unreadable path fails the run; no silent pass.
tokens_file="Sources/Offload/DesignKit/Tokens.swift"

missing=0
for target in "$tokens_file" "Sources/Offload/WizardShell.swift" "Sources/Offload/OffloadApp.swift"; do
  if [ ! -f "$target" ]; then
    echo "check: missing token-check target: $target" >&2
    missing=1
  fi
done
if [ "$missing" -ne 0 ]; then
  exit 1
fi

tmp_palette=""
tmp_files=""
tmp_style=""
cleanup() {
  for f in "$tmp_palette" "$tmp_files" "$tmp_style"; do
    if [ -n "$f" ]; then rm -f "$f"; fi
  done
}
trap cleanup EXIT

tmp_palette="$(mktemp "${TMPDIR:-/tmp}/offload-check.XXXXXX")"
tmp_files="$(mktemp "${TMPDIR:-/tmp}/offload-check.XXXXXX")"
tmp_style="$(mktemp "${TMPDIR:-/tmp}/offload-check.XXXXXX")"

# Palette. may be read only in Tokens.swift. grep exit 0 = matches, 1 = no
# match (fine), >1 = error (fail loud). Errors are kept in the temp file so
# they can be printed.
palette_rc=0
grep -rn "Palette\." Sources/Offload --include='*.swift' >"$tmp_palette" 2>&1 || palette_rc=$?
if [ "$palette_rc" -gt 1 ]; then
  echo "check: Palette. scan failed (grep exit $palette_rc):" >&2
  cat "$tmp_palette" >&2
  fail=1
else
  awk 'index($0, "DesignKit/Tokens.swift") == 0' "$tmp_palette" >"$tmp_style"
  if [ -s "$tmp_style" ]; then
    echo "check: Palette. must be read only in $tokens_file; found:" >&2
    cat "$tmp_style" >&2
    fail=1
  fi
fi

# Raw-style scan targets: DesignKit sources except Tokens.swift, plus the
# shell and the app entry. File lists stay newline-delimited in temp files and
# are read with IFS= so paths with spaces work.
find_rc=0
find Sources/Offload/DesignKit -name '*.swift' ! -name 'Tokens.swift' -print >"$tmp_files" || find_rc=$?
if [ "$find_rc" -ne 0 ]; then
  echo "check: could not list DesignKit sources (find exit $find_rc)" >&2
  fail=1
elif [ ! -s "$tmp_files" ]; then
  echo "check: no DesignKit sources found under Sources/Offload/DesignKit" >&2
  fail=1
fi
printf '%s\n' "Sources/Offload/WizardShell.swift" "Sources/Offload/OffloadApp.swift" >>"$tmp_files"

for pattern in '0x[0-9A-Fa-f]{6}' 'Color\(red' '\.font\(' 'systemName:' \
               'cornerRadius: *[0-9]' '\.cornerRadius\([0-9]' 'duration: *[0-9]'; do
  : >"$tmp_style"
  while IFS= read -r file; do
    grep_rc=0
    grep -HnE "$pattern" "$file" >>"$tmp_style" || grep_rc=$?
    if [ "$grep_rc" -gt 1 ]; then
      echo "check: raw style scan failed ($pattern) on $file (grep exit $grep_rc)" >&2
      fail=1
    fi
  done <"$tmp_files"
  if [ -s "$tmp_style" ]; then
    echo "check: raw style value ($pattern) outside $tokens_file:" >&2
    cat "$tmp_style" >&2
    fail=1
  fi
done

[ "$fail" -eq 0 ] || exit 1
echo "check: build, tests, import boundaries, and token checks OK"
