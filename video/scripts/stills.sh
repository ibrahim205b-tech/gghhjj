#!/usr/bin/env bash
# Render QC stills for the given frames: scripts/stills.sh 90 200 330 ...
set -e
cd "$(dirname "$0")/.."
COMP=${COMP:-InstagramEp01}
mkdir -p out/qc
npx remotion bundle src/index.ts --out-dir out/bundle >/dev/null 2>&1 || true
for f in "$@"; do
  npx remotion still out/bundle "$COMP" "out/qc/f$(printf %04d "$f").png" --frame="$f" --scale=0.5 2>&1 | grep -E "error|Error" || true
done
