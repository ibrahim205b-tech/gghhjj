import React from 'react';
import {AbsoluteFill, Html5Audio, staticFile, useCurrentFrame, useVideoConfig} from 'remotion';
import type {EpisodeConfig, StageCtx} from './types';
import {keys, keysObj, lerp, prog, sp} from './anim';
import {phoneGeom, PhoneState, phoneTransform, projectScreen} from './stage';
import {E, S} from '../theme/easings';
import {baseTheme, mergeTheme} from '../theme/tokens';
import {FontGate} from '../theme/fonts';
import {ThemeProvider, useTheme} from '../primitives/ThemeContext';
import {GridBackground} from '../primitives/GridBackground';
import {PhoneMockup} from '../primitives/PhoneMockup';
import {ScreenTrack} from '../primitives/ScreenTransition';
import {SelectionBox, Spotlight} from '../primitives/Selection';
import {CameraRig, resolveCamera} from '../primitives/Camera';
import {AnimatedCursor, resolveCursor} from '../primitives/AnimatedCursor';
import {LOCKUP, lockupLayout, SectionLabel, TitleLockup, TopBar} from '../primitives/Header';
import {CalloutCard, StatePill} from '../primitives/Chrome';
import {KaraokeCaption} from '../primitives/AnimatedTypography';

/**
 * Generic episode renderer. Everything visual is driven by `EpisodeConfig`; brand-specific
 * pieces (screens, hook, finale) are injected as render functions.
 *
 * Layer order (back → front): canvas grid · hook · camera[phone] · header scrim · header ·
 * brand icon · callouts · finale · pill · captions · cursor · disclaimer.
 */
export const Episode: React.FC<{config: EpisodeConfig}> = ({config}) => (
  <ThemeProvider theme={mergeTheme(baseTheme, config.theme)}>
    <FontGate>
      <EpisodeInner config={config} />
    </FontGate>
  </ThemeProvider>
);

const EpisodeInner: React.FC<{config: EpisodeConfig}> = ({config: c}) => {
  const frame = useCurrentFrame();
  const {fps, durationInFrames} = useVideoConfig();
  const t = useTheme();
  const g = phoneGeom(c.phone.width);
  const phone = keysObj<PhoneState>(frame, c.phone.keys, ['cx', 'cy', 's', 'rx', 'ry']);
  const cam = resolveCamera(frame, c.camera);
  const project = (sx: number, sy: number) => projectScreen(sx, sy, g, phone, cam);
  const ctx: StageCtx = {frame, theme: t, phone, cam, project};

  // Active screen decides the status bar tone (switches at the middle of a transition).
  const active = [...c.screens].reverse().find((s) => frame >= s.start + (s.transition?.frames ?? 0) / 2) ?? c.screens[0];
  const phoneOn = frame >= c.phone.keys[0].f;

  // Brand icon: appears in the hook, then flies into the header lockup (shared element).
  const L = lockupLayout(c.brand.lockupText, t);
  const fl = c.iconFlight;
  const flight = prog(frame, fl.from, fl.to, E.inOut);
  const appear = sp(frame, fl.appear, S.settle);
  const iconSize = lerp(fl.hookSize, LOCKUP.icon, flight);
  const iconX = lerp(fl.hookCenter.x, L.iconCenter.x, flight);
  const iconY = lerp(fl.hookCenter.y, L.iconCenter.y, flight) - Math.sin(Math.PI * flight) * 60;
  const iconExit = prog(frame, c.lockup.to, c.lockup.to + 14, E.in);

  const scrim = Math.min(1, Math.max(0, (cam.z - 1.04) / 0.08));
  const pillOpacity = keys(frame, c.pill.visible) * (1 - Math.min(1, Math.max(0, (cam.z - 1.04) / 0.08)));
  const pill = c.pill.label(frame);

  return (
    <AbsoluteFill style={{background: t.canvas.bg, overflow: 'hidden'}}>
      <GridBackground reveal={prog(frame, 0, 45, E.out)} shift={{x: (cam.cx - cam.fx) * (cam.z - 1) * 0.05, y: (cam.cy - cam.fy) * (cam.z - 1) * 0.05}} />

      {frame < c.hook.to && c.hook.render()}

      {phoneOn && (
        <CameraRig cam={cam}>
          <div
            style={{
              position: 'absolute',
              left: phone.cx - g.width / 2,
              top: phone.cy - g.height / 2,
              width: g.width,
              height: g.height,
              transform: phoneTransform(phone),
              transformOrigin: '50% 50%',
            }}
          >
            <PhoneMockup
              width={g.width}
              statusTone={active.statusTone ?? 'dark'}
              screenBg={active.statusTone === 'light' ? '#000' : '#fff'}
              screenOverlay={c.overlays.map((o, i) => (o.kind === 'spotlight' ? <Spotlight key={i} rect={o.rect} frame={frame} from={o.from} to={o.to} radius={o.radius} /> : null))}
              overlay={c.overlays.map((o, i) => (o.kind === 'selection' ? <SelectionBox key={i} rect={o.rect} frame={frame} from={o.from} to={o.to} label={o.label} /> : null))}
            >
              <ScreenTrack screens={c.screens} endFrame={durationInFrames} />
            </PhoneMockup>
          </div>
        </CameraRig>
      )}

      {/* scrim keeps the header legible when the camera pushes the phone under it */}
      <div style={{position: 'absolute', left: 0, right: 0, top: 0, height: 440, opacity: scrim, background: `linear-gradient(${t.canvas.bg} 0%, ${t.canvas.bg} 78%, rgba(250,250,250,0) 100%)`}} />

      <TopBar left={c.brand.topLeft} right={c.brand.topRight} frame={frame} start={8} />
      <TitleLockup text={c.brand.lockupText} frame={frame} from={c.lockup.from} to={c.lockup.to} />
      <SectionLabel sections={c.sections} frame={frame} />

      {frame >= fl.appear && iconExit < 1 && (
        <div
          style={{
            position: 'absolute',
            left: iconX - iconSize / 2,
            top: iconY - iconSize / 2,
            transform: `scale(${(0.55 + appear * 0.45) * (1 - iconExit * 0.3)}) rotate(${(1 - appear) * -14}deg)`,
            opacity: Math.min(1, appear * 1.6) * (1 - iconExit),
            filter: `blur(${(1 - Math.min(1, appear)) * 10}px)`,
          }}
        >
          {c.brand.icon({size: iconSize, draw: prog(frame, fl.appear + 8, fl.appear + 40, E.emph)})}
        </div>
      )}

      {c.callouts.map((co, i) => (
        <CalloutCard key={i} c={co} frame={frame} anchor={project(co.anchor.x, co.anchor.y)} />
      ))}

      {frame >= c.finale.from && c.finale.render(ctx)}

      <StatePill x={540} y={1640} ar={pill.ar} en={pill.en} opacity={pillOpacity} key2={pill.en} />

      <div style={{position: 'absolute', left: 60, right: 60, top: 1700}}>
        <KaraokeCaption captions={c.captions} frame={frame} fps={fps} style={{fontFamily: t.fonts.arabic, fontWeight: 600, fontSize: 46, lineHeight: 1.5}} />
      </div>

      <AnimatedCursor track={c.cursor} frame={frame} pos={resolveCursor(c.cursor, frame, project)} />

      <div style={{position: 'absolute', left: 0, right: 0, top: 1846, textAlign: 'center', fontFamily: t.fonts.latin, fontSize: 17, letterSpacing: '0.08em', color: t.ink.muted, opacity: prog(frame, 20, 44, E.out)}}>
        {c.brand.disclaimer}
      </div>

      {c.audio.voiceover && <Html5Audio src={staticFile(c.audio.voiceover)} />}
      {c.audio.music && <Html5Audio src={staticFile(c.audio.music)} volume={c.audio.musicVolume ?? 0.25} />}
    </AbsoluteFill>
  );
};
