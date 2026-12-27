# Production report — Al-Hajji "The Taste You Remember"

## Delivered
| Deliverable | Status |
|---|---|
| `out/final_alhajji_ad.mp4` | Done. 1080×1920, 30 fps (1560 frames), 52.0 s, H.264 High + AAC 320 kbps 48 kHz, −13.6 LUFS integrated, −0.9 dBTP |
| `out/final_alhajji_ad_4k.mp4` | Done. 2160×3840 render of the same edit (see the resolution note below) |
| `alhajji_logo_clean.png` | Done. 2048×2048 transparent PNG of the circular emblem |
| `alhajji_voiceover.wav` | **Not yet generated.** See "Missing resources" |
| `voiceover_script.md`, `media_sources.md`, `README.md` | Done |
| Remotion project source | `ad/` (Remotion 4.0.551, React 18) |
| QA | `qa/contact_sheet.jpg`, `qa/first_frame.jpg`, `qa/audio_waveform.png` |

## Edit (scene by scene)
| Time | Scene | Content |
|---|---|---|
| 0–5 s | Hook | First frame is a macro of a cheeseburger on black (no black opening). Slow push-in, then a warm burger close-up. |
| 5–14 s | Craving | Amber flash and impact. Chicken wing drop (slow motion at source), patty on the plancha, pizza slice pull, burger flip, flames under skewers with a speed ramp (2× → 0.6×), fries falling past a burger. Whip-pan transitions. |
| 14–27 s | Craft | Fries in hot oil (speed ramp), pizza into the oven (cinematic 16:9 window), pizza baking, live charcoal, chicken skewers, burger assembly, sauce drizzle, and the restaurant's own grilled chicken on rice. Kinetic labels: قلي، خَبز، فحم، شوي، تحضير، صوص، تقديم. |
| 27–40 s | Food explosion | Five category cards, 01–05: البركر، الكنتاكي (the restaurant's own bucket photo)، البيتزا، المشويات، رز ودجاج. |
| 40–43.6 s | Hero | Burger hero shot pushing in, gold vignette, fade to the brand. |
| 43.6–52 s | Brand | Original Al-Hajji emblem springs in with a gold halo, a light sweep, flames, smoke and rising embers. «مطعم الحجي» / «الطعم اللي يستاهل ترجعله», then «اطلب هسه... وخلي الباقي علينا» and the restaurant's real number 07700240001. |

Finishing on every frame: warm amber soft-light grade, vignette, animated film grain.
Each clip is graded in prep (slight contrast, warm highlights, cooler blacks), without over-saturation.

## Generated / acquired assets
- **Stock footage:** 19 Mixkit clips (Mixkit Free License, commercial use allowed), listed in `media_sources.md`.
  Clips with pork, ham or bacon were rejected (e.g. a ribs clip, a ham pizza, and a burger with what looked like bacon).
- **Client material:** the restaurant's grilled chicken and rice video, and the bucket photo from their stories.
- **Logo:** circle detected automatically from the yellow disc, cropped and upscaled to 2048 px, edge-preserving
  denoise and light sharpening, anti-aliased circular alpha. The portrait, the Arabic name and the yellow
  identity are unchanged.
- **Music and SFX:** an original score in D Hijaz with an oud-like plucked motif, a 100 BPM pulse, sub bass, and
  impacts, risers and whooshes timed to the cut list. Sizzle, frying bubbles, charcoal crackle and flame rumble
  sit under the matching shots. Everything is synthesized in `audio/sound.py`, with no third-party audio.

## Resolution and frame rate
- Mixkit only serves **1280×720** without an account. The 9:16 full-bleed shots are cropped from that,
  so the footage in them is upscaled, while the 16:9 "window" shots keep their native sharpness.
- The 4K file is rendered at 2160×3840 (`--scale=2`). Typography, logo and graphics are true 4K;
  the stock footage inside is upscaled 720p. No footage was native 4K.
- All footage was conformed to 30 fps. No source was native 60 fps, so no 60 fps slow motion is claimed.
  The slow-motion shots are slow motion in the original clips, and the speed ramps are 2× → 0.6×.

## Voice generation
- Engine: ElevenLabs `eleven_v4`, chosen voice "Sarmad – Warm Iraqi Arabic Voice" (Baghdadi accent, made for commercials).
- The single generation attempt was refused by the service: *"Free generations are busy right now ... Nothing was
  charged"*. No voiceover file exists yet, and the delivered video has **music and sound design only**.
- The account has about 8,400 free characters left; the script needs about 300.
- Once generated, run `python3 audio/mix.py out/video_1080_silent.mp4 out/final_alhajji_ad.mp4 out/alhajji_voiceover.wav`.
  It splits the take into its 6 phrases, places them on the cues in `src/timeline.json`, and ducks the music by 9 dB.

## Missing resources and limitations
1. **Logo file `/mnt/data/1000204212.jpg`** was not available in this environment. The emblem was taken from
   the restaurant's story avatar, which is only 120 px. The Arabic name is legible, but the **phone digits around
   the edge are not legible** in that source. They were left as they are, not retouched or invented. A full-resolution
   logo file would fix this.
2. **AI video generation:** ElevenLabs video needs a paid plan, and Creative Claw has 0 credits. No AI video was generated.
3. **Pexels and Pixabay:** the network allowed them, but both sites returned HTTP 403 to automated requests.
4. **Voiceover:** not generated yet (see above).
5. **Licensed music:** no licensed track was available, so the score is original.

## QA performed
- First frame: food (burger macro), mean luma 82/255. `blackdetect` finds no black segments.
- Every scene checked on frame grabs (`qa/contact_sheet.jpg`). One defect was found and fixed: the dots of ي in the
  kinetic labels were clipped by the text mask, so the mask was enlarged and the video re-rendered.
- Arabic text checked: category titles, labels, brand name, tagline and CTA.
- Stream check: 1080×1920, 30/1 fps, 1560 frames, 52.000 s, AAC stereo 48 kHz. A full decode pass has no errors.
- Loudness: −13.6 LUFS integrated, −0.9 dBTP (social media target −14 LUFS).
