import React from 'react';
import {E} from '../theme/easings';
import {prog} from '../engine/anim';
import type {Section} from '../engine/types';
import {textWidth} from '../theme/fonts';
import {useTheme} from './ThemeContext';
import {WordReveal} from './AnimatedTypography';

export const TopBar: React.FC<{left: string; right: string; frame: number; start: number}> = ({left, right, frame, start}) => {
  const t = useTheme();
  const p = prog(frame, start, start + 20, E.out);
  const s: React.CSSProperties = {fontFamily: t.fonts.latin, fontWeight: 500, fontSize: 19, letterSpacing: '0.16em', color: t.ink.body, position: 'absolute', top: 58};
  return (
    <div style={{opacity: p, transform: `translateY(${(1 - p) * -8}px)`}}>
      <div style={{...s, left: 64}}>{left}</div>
      <div style={{...s, right: 64}}>{right}</div>
    </div>
  );
};

export const LOCKUP = {y: 166, icon: 82, gap: 20, padX: 16, font: (t: ReturnType<typeof useTheme>) => `500 52px ${t.fonts.latin}`};

/** Computes the lockup layout from the real text width (fonts are loaded before render). */
export const lockupLayout = (text: string, t: ReturnType<typeof useTheme>) => {
  const tw = textWidth(text, LOCKUP.font(t));
  const boxW = tw + LOCKUP.padX * 2;
  const total = LOCKUP.icon + LOCKUP.gap + boxW;
  const left = 540 - total / 2;
  return {iconCenter: {x: left + LOCKUP.icon / 2, y: LOCKUP.y}, boxLeft: left + LOCKUP.icon + LOCKUP.gap, boxW, textW: tw};
};

/** Title inside a Figma text-selection box: text inks in, box sweeps, carets + handles pop. */
export const TitleLockup: React.FC<{text: string; frame: number; from: number; to?: number}> = ({text, frame, from, to}) => {
  const t = useTheme();
  const L = lockupLayout(text, t);
  const ink = prog(frame, from, from + 14, E.out);
  const sweep = prog(frame, from + 6, from + 26, E.emph);
  const handles = prog(frame, from + 22, from + 32, E.out);
  const exit = to === undefined ? 0 : prog(frame, to, to + 14, E.in);
  const enter = prog(frame, from - 2, from + 8, E.out);
  const h = 76;
  if (enter <= 0) return null;
  return (
    <div style={{position: 'absolute', left: L.boxLeft, top: LOCKUP.y - h / 2, width: L.boxW, height: h, opacity: enter * (1 - exit), transform: `translateY(${exit * -12}px)`}}>
      <div style={{position: 'absolute', inset: 0, background: t.accentSoft, transformOrigin: '0 50%', transform: `scaleX(${sweep})`}} />
      <div
        style={{
          position: 'absolute',
          left: LOCKUP.padX,
          top: 0,
          lineHeight: `${h}px`,
          font: LOCKUP.font(t),
          color: t.ink.strong,
          opacity: 0.25 + ink * 0.75,
          filter: `blur(${(1 - ink) * 4}px)`,
          whiteSpace: 'nowrap',
        }}
      >
        {text}
      </div>
      {/* carets */}
      {[0, 1].map((side) => (
        <div key={side} style={{position: 'absolute', [side ? 'right' : 'left']: -1.5, top: 2, width: 3, height: h - 4, background: t.accent, opacity: handles, transform: `scaleY(${handles})`}} />
      ))}
      <div style={{position: 'absolute', left: -7, top: -12, width: 14, height: 14, borderRadius: 7, background: t.accent, transform: `scale(${handles})`}} />
      <div style={{position: 'absolute', right: -7, bottom: -12, width: 14, height: 14, borderRadius: 7, background: t.accent, transform: `scale(${handles})`}} />
    </div>
  );
};

/** Section label: Latin eyebrow + Arabic title. Previous section exits as the next one enters. */
export const SectionLabel: React.FC<{sections: Section[]; frame: number; y?: number}> = ({sections, frame, y = 236}) => {
  const t = useTheme();
  return (
    <>
      {sections.map((s, i) => {
        if (frame < s.from - 2 || frame > s.to + 14) return null;
        const pe = prog(frame, s.from, s.from + 14, E.out);
        const ex = prog(frame, s.to, s.to + 12, E.in);
        return (
          <div key={i} style={{position: 'absolute', left: 0, right: 0, top: y}}>
            <div
              style={{
                textAlign: 'center',
                fontFamily: t.fonts.latin,
                fontWeight: 500,
                fontSize: 19,
                letterSpacing: '0.22em',
                color: t.accent,
                opacity: pe * (1 - ex),
                transform: `translateY(${(1 - pe) * 8 - ex * 8}px)`,
              }}
            >
              {s.eyebrow}
            </div>
            <WordReveal
              words={s.title}
              frame={frame}
              start={s.from + 4}
              exitAt={s.to}
              stagger={4}
              style={{marginTop: 4, fontFamily: t.fonts.arabic, fontWeight: 600, fontSize: 46, lineHeight: 1.45}}
            />
          </div>
        );
      })}
    </>
  );
};
