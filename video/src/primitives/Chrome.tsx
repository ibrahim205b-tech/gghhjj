import React from 'react';
import {E, S} from '../theme/easings';
import {prog, sp} from '../engine/anim';
import type {Callout} from '../engine/types';
import {useTheme} from './ThemeContext';

/** Pill under the phone: "Arabic · English" state label. Content crossfades on change. */
export const StatePill: React.FC<{x: number; y: number; ar: string; en: string; opacity: number; key2: string}> = ({x, y, ar, en, opacity, key2}) => {
  const t = useTheme();
  if (opacity <= 0.001) return null;
  return (
    <div
      style={{
        position: 'absolute',
        left: x,
        top: y,
        transform: `translate(-50%, -50%) translateY(${(1 - opacity) * 10}px)`,
        opacity,
        display: 'flex',
        alignItems: 'center',
        gap: 12,
        padding: '12px 24px',
        borderRadius: 999,
        background: t.accent,
        color: '#fff',
        boxShadow: '0 10px 24px -10px rgba(10,132,255,0.55), 0 2px 4px rgba(10,40,90,0.12)',
        whiteSpace: 'nowrap',
      }}
    >
      <span style={{fontFamily: t.fonts.arabic, fontWeight: 600, fontSize: 23}}>{ar}</span>
      <span style={{width: 5, height: 5, borderRadius: 3, background: 'rgba(255,255,255,0.6)'}} />
      <span key={key2} style={{fontFamily: t.fonts.latin, fontWeight: 500, fontSize: 22, letterSpacing: '0.04em'}}>
        {en}
      </span>
    </div>
  );
};

/** Annotation card linked to a UI anchor by a drawn leader line. */
export const CalloutCard: React.FC<{c: Callout; frame: number; anchor: {x: number; y: number}}> = ({c, frame, anchor}) => {
  const t = useTheme();
  const line = prog(frame, c.from, c.from + 14, E.emph);
  const card = sp(frame, c.from + 8, S.soft);
  const out = prog(frame, c.to, c.to + 12, E.in);
  if (frame < c.from || out >= 1) return null;
  const cardH = 92;
  const end = {x: c.card.x, y: c.card.y + cardH / 2};
  const mid = {x: end.x - 46, y: end.y};
  const path = `M ${anchor.x} ${anchor.y} L ${mid.x} ${mid.y} L ${end.x} ${end.y}`;
  return (
    <div style={{position: 'absolute', inset: 0, opacity: 1 - out, pointerEvents: 'none'}}>
      <svg width={1080} height={1920} style={{position: 'absolute', inset: 0, overflow: 'visible'}}>
        <path d={path} fill="none" stroke={t.accent} strokeWidth={2} pathLength={1} strokeDasharray={`${line} 1`} strokeLinecap="round" />
        <circle cx={anchor.x} cy={anchor.y} r={7 * line} fill="#fff" stroke={t.accent} strokeWidth={2.5} />
      </svg>
      <div
        style={{
          position: 'absolute',
          left: c.card.x,
          top: c.card.y,
          height: cardH,
          display: 'flex',
          alignItems: 'center',
          gap: 18,
          padding: '0 28px 0 18px',
          borderRadius: 24,
          background: '#fff',
          boxShadow: '0 1px 2px rgba(16,24,40,0.08), 0 18px 40px -14px rgba(16,24,40,0.22)',
          opacity: card,
          transform: `translateX(${(1 - card) * 24}px) scale(${0.92 + card * 0.08})`,
          transformOrigin: '0 50%',
        }}
      >
        <div style={{width: 56, height: 56, borderRadius: 16, background: '#F4F5F7', display: 'flex', alignItems: 'center', justifyContent: 'center'}}>{c.icon}</div>
        <div>
          <div style={{fontFamily: t.fonts.latin, fontWeight: 600, fontSize: 30, color: t.ink.strong, lineHeight: 1.1}}>{c.value}</div>
          <div style={{fontFamily: t.fonts.latin, fontWeight: 500, fontSize: 17, letterSpacing: '0.14em', color: t.ink.muted, marginTop: 3}}>{c.label}</div>
        </div>
      </div>
    </div>
  );
};

/** Closing call-to-action button with spring entrance, press state and ripple. */
export const FinalCTA: React.FC<{label: string; frame: number; from: number; clickAt: number; x: number; y: number; gradient: string}> = ({label, frame, from, clickAt, x, y, gradient}) => {
  const t = useTheme();
  const p = sp(frame, from, S.pop);
  const press = frame >= clickAt - 2 && frame <= clickAt + 10 ? (frame < clickAt + 2 ? prog(frame, clickAt - 2, clickAt + 2) : 1 - prog(frame, clickAt + 2, clickAt + 10, E.out)) : 0;
  const ripple = prog(frame, clickAt, clickAt + 22, E.out);
  if (frame < from) return null;
  return (
    <div style={{position: 'absolute', left: x, top: y, transform: `translate(-50%, -50%) scale(${(0.6 + p * 0.4) * (1 - press * 0.05)})`, opacity: Math.min(1, p * 1.4)}}>
      {frame >= clickAt && (
        <div style={{position: 'absolute', inset: -4, borderRadius: 999, border: `3px solid ${t.accent}`, transform: `scale(${1 + ripple * 0.25})`, opacity: (1 - ripple) * 0.7}} />
      )}
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: 16,
          padding: '22px 40px',
          borderRadius: 999,
          backgroundImage: gradient,
          color: '#fff',
          fontFamily: t.fonts.latin,
          fontWeight: 500,
          fontSize: 30,
          letterSpacing: '0.04em',
          whiteSpace: 'nowrap',
          boxShadow: '0 20px 40px -16px rgba(150,47,191,0.55), 0 2px 6px rgba(16,24,40,0.15)',
        }}
      >
        {label}
        <svg width={26} height={26} viewBox="0 0 24 24">
          <path d="M5 12h13M13 6l6 6-6 6" fill="none" stroke="#fff" strokeWidth={2.4} strokeLinecap="round" strokeLinejoin="round" />
        </svg>
      </div>
    </div>
  );
};
