#!/bin/sh
# Capture all 5 wizard steps in light and dark mode, window-only.
# Usage: sh scripts/snap.sh [out-dir]   (default /tmp/offload-shots)
# Launches .build/Offload.app in snapshot mode (OFFLOAD_SNAPSHOT_STEP /
# _APPEARANCE / _DIR — demo state), waits for the window number in
# <dir>/ready, captures that window with `screencapture -l`, writes
# <out>/<appearance>-step<N>.png. POSIX sh.
set -eu

cd "$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"

OUT="${1:-/tmp/offload-shots}"
BIN=".build/Offload.app/Contents/MacOS/Offload"

sh scripts/make-app.sh
mkdir -p "$OUT"

# Wake the display: a sleeping display makes `screencapture -l` fail.
if command -v caffeinate >/dev/null 2>&1; then
  caffeinate -u -t 2 || true
fi

for appearance in light dark; do
  for step in 1 2 3 4 5; do
    work="$(mktemp -d "${TMPDIR:-/tmp}/offload-snap.XXXXXX")"
    OFFLOAD_SNAPSHOT_STEP="$step" \
    OFFLOAD_SNAPSHOT_APPEARANCE="$appearance" \
    OFFLOAD_SNAPSHOT_DIR="$work" \
      "$BIN" >/dev/null 2>&1 &
    pid=$!

    i=0
    while [ ! -f "$work/ready" ] && [ "$i" -lt 150 ]; do
      sleep 0.1
      i=$((i + 1))
    done
    if [ ! -f "$work/ready" ]; then
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      rm -f "$work/ready"
      rmdir "$work" 2>/dev/null || true
      echo "snap: $appearance step $step never became ready" >&2
      exit 1
    fi

    wid="$(cat "$work/ready")"
    sleep 0.5
    shot="$OUT/$appearance-step$step.png"
    screencapture -x -l"$wid" "$shot"

    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    rm -f "$work/ready"
    rmdir "$work" 2>/dev/null || true

    if [ ! -s "$shot" ]; then
      echo "snap: empty capture $shot" >&2
      exit 1
    fi
    echo "SNAPSHOT $shot"
  done
done

echo "snap: 10 snapshots in $OUT"
