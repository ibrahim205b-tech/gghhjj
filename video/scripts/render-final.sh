#!/usr/bin/env bash
# Final master: 1080×1920, 30 fps, H.264 High, yuv420p (TV range, BT.709), AAC, faststart.
set -e
cd "$(dirname "$0")/.."
COMP=${COMP:-InstagramEp01}
NAME=${NAME:-instagram-ep01}
mkdir -p out renders
npx remotion render src/index.ts "$COMP" "out/$NAME-master.mp4"
ffmpeg -v error -i "out/$NAME-master.mp4" -vf "scale=in_range=pc:out_range=tv,format=yuv420p" \
  -c:v libx264 -preset slow -crf 16 -profile:v high -pix_fmt yuv420p -color_range tv \
  -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a aac -b:a 192k -movflags +faststart \
  "renders/$NAME.mp4" -y
ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,pix_fmt,nb_frames:format=duration -of compact "renders/$NAME.mp4"
