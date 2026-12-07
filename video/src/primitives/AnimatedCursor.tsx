import React from 'react';
import {E} from '../theme/easings';
import {keys, prog, tween} from '../engine/anim';
import type {CursorTrack} from '../engine/types';
import {useTheme} from './ThemeContext';

type Pt = {x: number; y: number};

/**
 * Resolves the cursor position for a frame. Each key is projected to canvas space at the
 * current frame (so the cursor stays glued to UI while the camera/phone moves), then the
 * segment is interpolated along a gentle arc with an ease-in-out profile.
 */
export const resolveCursor = (track: CursorTrack, f: number, project: (x: number, y: number) => Pt): Pt => {
  const toCanvas = (k: CursorTrack['keys'][number]) => (k.space === 'canvas' ? {x: k.x, y: k.y} : project(k.x, k.y));
  const ks = track.keys;
  if (f <= ks[0].f) return toCanvas(ks[0]);
  for (let i = 1; i < ks.length; i++) {
    if (f <= ks[i].f) {
      const a = toCanvas(ks[i - 1]);
      const b = toCanvas(ks[i]);
      const t = prog(f, ks[i - 1].f, ks[i].f, ks[i].ease ?? E.inOut);
      const dx = b.x - a.x;
      const dy = b.y - a.y;
      const arc = (ks[i].arc ?? 0.12) * Math.sin(Math.PI * t);
      return {x: a.x + dx * t - dy * arc, y: a.y + dy * t + dx * arc};
    }
  }
  return toCanvas(ks[ks.length - 1]);
};

/** macOS-style arrow with a collaborator badge, click press + ripple, and hold state. */
export const AnimatedCursor: React.FC<{track: CursorTrack; frame: number; pos: Pt; scale?: number}> = ({track, frame, pos, scale = 1.55}) => {
  const t = useTheme();
  const opacity = keys(frame, track.visible);
  if (opacity <= 0.001) return null;
  let press = 0;
  let ripple: {p: number} | null = null;
  for (const c of track.clicks) {
    if (frame >= c - 3 && frame <= c + 10) press = Math.max(press, frame < c + 2 ? prog(frame, c - 3, c + 1, E.out) : 1 - prog(frame, c + 2, c + 10, E.out));
    if (frame >= c && frame <= c + 18) ripple = {p: prog(frame, c, c + 18, E.out)};
  }
  let hold = 0;
  for (const [a, b] of track.holds) hold = Math.max(hold, Math.min(prog(frame, a - 4, a + 2, E.out), 1 - prog(frame, b, b + 6, E.out)));
  const s = scale * (1 - press * 0.16 - hold * 0.1);
  return (
    <div style={{position: 'absolute', left: 0, top: 0, opacity, pointerEvents: 'none', zIndex: 900}}>
      {hold > 0 && (
        <div style={{position: 'absolute', left: pos.x - 26, top: pos.y - 26, width: 52, height: 52, borderRadius: 26, background: t.accent, opacity: hold * 0.18, transform: `scale(${0.6 + hold * 0.4})`}} />
      )}
      {ripple && (
        <div
          style={{
            position: 'absolute',
            left: pos.x,
            top: pos.y,
            width: 0,
            height: 0,
          }}
        >
          <div
            style={{
              position: 'absolute',
              left: -40,
              top: -40,
              width: 80,
              height: 80,
              borderRadius: 40,
              border: `3px solid ${t.accent}`,
              transform: `scale(${tween(ripple.p, 0, 1, 0.2, 1)})`,
              opacity: (1 - ripple.p) * 0.7,
            }}
          />
        </div>
      )}
      <svg
        width={40}
        height={44}
        viewBox="-2 -2 40 44"
        style={{position: 'absolute', left: pos.x - 2 * s, top: pos.y - 2 * s, transform: `scale(${s})`, transformOrigin: '2px 2px', overflow: 'visible', filter: 'drop-shadow(0 3px 4px rgba(0,0,0,0.22))'}}
      >
        <path d="M0 0 L0 24.5 L6.2 18.6 L10.6 28.4 L14.6 26.7 L10.2 17.2 L18.6 17.2 Z" fill="#0B0C10" stroke="#fff" strokeWidth={1.7} strokeLinejoin="round" />
        <circle cx={22} cy={30} r={6.6} fill={t.accent} stroke="#fff" strokeWidth={2} />
      </svg>
    </div>
  );
};
