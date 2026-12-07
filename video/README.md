# Showcase Video System

A reusable Remotion production system for premium 9:16 app showcase videos (1080×1920).
It is completely isolated from the Flutter app in this repository. Nothing outside `video/` is touched.

**Episode 01:** Instagram, an *unofficial* conceptual redesign. It is not affiliated with Instagram or Meta.
The interfaces are original concept mockups, and all imagery is procedurally drawn in SVG. All accounts are fictional, except the creator's own handle on the closing card.

## Commands

```bash
npm install            # pinned deps (Remotion 4.0.549, React 19.1.1)
npm run fonts          # one-time: download IBM Plex Sans Arabic + Jost into public/fonts
npm run studio         # live preview / scrub timeline
npm run stills -- 300 640 1000   # QC stills (half scale) → out/qc/
npm run qc             # half-scale preview + contact sheet + blank/flash frame scan
npm run render         # final master → renders/instagram-ep01.mp4
```

Rendering uses the pre-installed Chromium headless shell (`remotion.config.ts`, overridable via `REMOTION_BROWSER`) and the system FFmpeg.

## Architecture

```
src/
  theme/        tokens.ts (colours, shadows, mergeTheme) · easings.ts (named curves + spring presets) · fonts.tsx (local font loader + text measurement)
  engine/       anim.ts (tween/keys/spring helpers) · stage.ts (phone 3D + camera projection) · types.ts (EpisodeConfig) · Episode.tsx (generic renderer)
  primitives/   GridBackground · PhoneMockup · AnimatedCursor · Selection (SelectionBox, Spotlight) · Camera (CameraRig, cameraZoom, cameraPan)
                ScreenTransition (TransitionSeries presentations: launch, expand, cube, pushUp, tab) · AnimatedTypography (WordReveal, LetterRise, TypeOn, KaraokeCaption)
                GradientElements · Header (TopBar, TitleLockup, SectionLabel) · Chrome (StatePill, CalloutCard, FinalCTA) · FollowCard
  brands/instagram/  InstagramIcon · icons · Art (procedural imagery) · ui (StoryRing, Post, TabBar, likes) · screens (Feed, Story, Reels, Explore, PostDetail, Profile) · scenes (hook + finale)
  episodes/instagram-ep01/episode.tsx   ← the only file that defines this video
public/
  fonts/                                 local woff2 + manifest
  episodes/instagram-ep01/audio/         voiceover-placeholder.m4a (silent)
  episodes/instagram-ep01/captions.json  word timestamps (empty until a real voiceover exists)
```

The key idea is that the cursor, callouts and selections are authored in **phone-screen coordinates** (393×852 logical points).
`stage.ts` projects them through the phone's 3D transform and the camera every frame, so they stay locked to the UI during any zoom, pan or tilt.

## New episode

1. Copy `src/episodes/instagram-ep01/` and register it in `src/Root.tsx`.
2. Provide screens. These can be brand components (like `brands/instagram/screens.tsx`) or any React node, including `<Img>` screenshots at 393×852.
3. Edit the scene anchors in `T`. Every camera, cursor, overlay and section key is relative to them.
4. Override `theme` (accent, brand gradient, fonts, grid) as needed.

## Voiceover and captions

- Replace `audio.voiceover` with your recording. The visuals don't need rebuilding; retime only the `T` anchors if pacing changes.
- Put word timestamps in `captions.json` as `[{"text": "كلمة", "startMs": 0, "endMs": 400, "highlight": true}]`. These can come from any transcription tool, corrected by hand. The engine pages them into short lines and highlights word by word. Arabic is animated per *word* only, so letter joining is never broken.
- No Arabic narration is generated or invented. The `CaptionEngineTest` composition verifies the engine on a known line.

## Closing account card

`ACCOUNT` in `episode.tsx` sets the handle (`@sxx.t`), the invitation line and the avatar.
To use the real profile photo, save it as `public/episodes/instagram-ep01/account/avatar.jpg`, set `avatar: 'episodes/instagram-ep01/account/avatar.jpg'`, then run `npm run render`.
