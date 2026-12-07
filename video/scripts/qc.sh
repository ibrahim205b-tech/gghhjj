#!/usr/bin/env bash
# Full QC pass: half-scale preview, contact sheet, blank/flash frame scan.
set -e
cd "$(dirname "$0")/.."
COMP=${COMP:-InstagramEp01}
mkdir -p out/qc
npx remotion render src/index.ts "$COMP" out/preview-half.mp4 --scale=0.5 --crf=24 --x264-preset=veryfast
ffmpeg -v error -i out/preview-half.mp4 -vf "fps=1/2,scale=180:-1,tile=9x3" -frames:v 1 out/qc/preview_sheet.png -y
ffmpeg -i out/preview-half.mp4 -vf "signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-" -f null - 2>/dev/null \
  | grep -o "YAVG=[0-9.]*" | awk -F= '{v=$2;n++; if(n>1){d=v-p;if(d<0)d=-d;if(d>20)print "flash/jump at frame",n-1}; if(v<20)print "blank frame",n-1; p=v} END{print "scanned",n,"frames"}'
echo "Contact sheet: out/qc/preview_sheet.png"
