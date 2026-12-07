import React from 'react';
import {E} from '../theme/easings';
import {envelope, prog} from '../engine/anim';
import type {Rect} from '../engine/stage';
import {SCREEN_H, SCREEN_W} from '../engine/stage';
import {useTheme} from './ThemeContext';

/** Figma-style selection: hairline frame, square handles, optional dimension tag. */
export const SelectionBox: React.FC<{rect: Rect; frame: number; from: number; to: number; label?: string}> = ({rect, frame, from, to, label}) => {
  const t = useTheme();
  const vis = envelope(frame, from, to, 8, 8, E.out);
  if (vis <= 0) return null;
  const grow = prog(frame, from, from + 12, E.out);
  const handles = prog(frame, from + 5, from + 14, E.out);
  const pad = (1 - grow) * 10;
  const r = {x: rect.x + pad, y: rect.y + pad, w: rect.w - pad * 2, h: rect.h - pad * 2};
  const hs = 6.5;
  const corners = [
    [r.x, r.y],
    [r.x + r.w, r.y],
    [r.x, r.y + r.h],
    [r.x + r.w, r.y + r.h],
  ];
  return (
    <div style={{position: 'absolute', inset: 0, opacity: vis, pointerEvents: 'none', zIndex: 80}}>
      <div style={{position: 'absolute', left: r.x, top: r.y, width: r.w, height: r.h, border: `1.6px solid ${t.accent}`, background: t.accentSoft, borderRadius: 1}} />
      {corners.map(([x, y], i) => (
        <div
          key={i}
          style={{
            position: 'absolute',
            left: x - hs / 2,
            top: y - hs / 2,
            width: hs,
            height: hs,
            background: '#fff',
            border: `1.5px solid ${t.accent}`,
            transform: `scale(${handles})`,
          }}
        />
      ))}
      {label && (
        <div
          style={{
            position: 'absolute',
            left: r.x + r.w / 2,
            top: r.y + r.h + 9,
            transform: `translateX(-50%) translateY(${(1 - handles) * -4}px)`,
            opacity: handles,
            background: t.accent,
            color: '#fff',
            fontFamily: t.fonts.latin,
            fontWeight: 500,
            fontSize: 10.5,
            letterSpacing: 0.3,
            padding: '3px 7px',
            borderRadius: 4,
            whiteSpace: 'nowrap',
          }}
        >
          {label}
        </div>
      )}
    </div>
  );
};

/** Dims everything on the screen except a rounded rectangle. */
export const Spotlight: React.FC<{rect: Rect; frame: number; from: number; to: number; radius?: number; strength?: number}> = ({rect, frame, from, to, radius = 12, strength = 0.48}) => {
  const vis = envelope(frame, from, to, 10, 10, E.standard);
  if (vis <= 0) return null;
  const {x, y, w, h} = rect;
  const r = radius;
  const hole = `M${x + r} ${y} H${x + w - r} A${r} ${r} 0 0 1 ${x + w} ${y + r} V${y + h - r} A${r} ${r} 0 0 1 ${x + w - r} ${y + h} H${x + r} A${r} ${r} 0 0 1 ${x} ${y + h - r} V${y + r} A${r} ${r} 0 0 1 ${x + r} ${y} Z`;
  return (
    <svg width={SCREEN_W} height={SCREEN_H} style={{position: 'absolute', inset: 0, zIndex: 40, pointerEvents: 'none'}}>
      <path d={`M0 0 H${SCREEN_W} V${SCREEN_H} H0 Z ${hole}`} fillRule="evenodd" fill={`rgba(14,16,24,${strength * vis})`} />
    </svg>
  );
};
