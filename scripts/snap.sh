#!/bin/sh
# Capture all 5 wizard steps in light and dark mode, window-only, plus the
# forced states (scanning, empty selection) in <out>/states.
# Usage: sh scripts/snap.sh [out-dir]   (default /tmp/offload-shots)
# Launches .build/Offload.app in snapshot mode (OFFLOAD_SNAPSHOT_STEP /
# _APPEARANCE / _DIR, optional _SCENARIO — demo state), waits for the window
# number in <dir>/ready, captures that window with `screencapture -l`. POSIX sh.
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

# snap_one <appearance> <step> <scenario-or-empty> <shot>
snap_one() {
  appearance="$1"
  step="$2"
  scenario="$3"
  shot="$4"
  work="$(mktemp -d "${TMPDIR:-/tmp}/offload-snap.XXXXXX")"
  OFFLOAD_SNAPSHOT_STEP="$step" \
  OFFLOAD_SNAPSHOT_APPEARANCE="$appearance" \
  OFFLOAD_SNAPSHOT_DIR="$work" \
  OFFLOAD_SNAPSHOT_SCENARIO="$scenario" \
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
    echo "snap: $appearance step $step ($scenario) never became ready" >&2
    exit 1
  fi

  wid="$(cat "$work/ready")"
  sleep 0.5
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
}

for appearance in light dark; do
  for step in 1 2 3 4 5; do
    snap_one "$appearance" "$step" "" "$OUT/$appearance-step$step.png"
  done
done

mkdir -p "$OUT/states"
for appearance in light dark; do
  snap_one "$appearance" 1 scanning "$OUT/states/$appearance-scanning-step1.png"
  snap_one "$appearance" 2 scanning "$OUT/states/$appearance-scanning-step2.png"
  snap_one "$appearance" 2 empty "$OUT/states/$appearance-empty-selection-step2.png"
done

echo "snap: 10 snapshots in $OUT, 6 states in $OUT/states"
