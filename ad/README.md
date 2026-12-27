# AL HAJJI — THE TASTE YOU REMEMBER
### مطعم الحجي — الطعم اللي يستاهل ترجعله

A vertical 9:16 commercial for مطعم الحجي, built with **Remotion + FFmpeg**.

| File | What it is |
|---|---|
| `out/final_alhajji_ad.mp4` | Final 1080×1920, 30 fps, 52 s, H.264 + AAC 320k |
| `out/final_alhajji_ad_4k.mp4` | Same spot rendered at 2160×3840 |
| `out/alhajji_voiceover.wav` | Voiceover, once generated (see below) |
| `public/brand/alhajji_logo_clean.png` | Logo extracted to a 2048 px transparent PNG (also `alhajji_logo_clean.png` here) |
| `qa/contact_sheet.jpg` | One frame every 2 s |
| `voiceover_script.md` | Script, cue times and voice direction |
| `media_sources.md` | Every clip, its source and its license |
| `PRODUCTION_REPORT.md` | What was made, how, and what is still missing |

## Structure
```
ad/
  src/timeline.json   ← the edit: every shot, its start/end, transition, labels and VO cues
  src/AlHajjiAd.tsx   ← Remotion composition (shots, category titles, brand reveal, grade, grain)
  prep/shots.json     ← source clip, in-point, length, reframing (9:16 crop / 16:9 window), speed ramps
  prep/fetch.sh       ← re-downloads the Mixkit clips
  prep/prep.py        ← cuts, reframes, grades and conforms every shot to 30 fps → public/seg/
  audio/sound.py      ← original score + sound design, locked to the cut list → out/music_sfx.wav
  audio/mix.py        ← places VO phrases on their cues, ducks the music, -14 LUFS, muxes
  stills.mjs          ← renders chosen frames for QA
```

## Rebuild from scratch
```sh
cd ad && npm install
sh prep/fetch.sh                       # + copy the client clip to public/stock/own_grill_rice.mp4
python3 prep/prep.py                   # → public/seg/*.mp4
python3 audio/sound.py                 # → out/music_sfx.wav
npx remotion render src/index.ts AlHajjiAd out/video_1080_silent.mp4 --muted
npx remotion render src/index.ts AlHajjiAd out/video_4k_silent.mp4 --muted --scale=2
python3 audio/mix.py out/video_1080_silent.mp4 out/final_alhajji_ad.mp4 [out/alhajji_voiceover.wav]
python3 audio/mix.py out/video_4k_silent.mp4   out/final_alhajji_ad_4k.mp4 [out/alhajji_voiceover.wav]
```
Adding or replacing the voiceover only needs the last two commands. The picture does not have to be re-rendered.
To change the edit, edit `src/timeline.json` and preview it with `npm run studio`.
