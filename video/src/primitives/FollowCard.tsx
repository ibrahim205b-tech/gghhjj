import React from 'react';
import {Img, staticFile} from 'remotion';
import {E, S} from '../theme/easings';
import {lerp, prog, sp} from '../engine/anim';
import type {Word} from '../engine/types';
import {useTheme} from './ThemeContext';
import {GradientRing} from './GradientElements';
import {LetterRise, WordReveal} from './AnimatedTypography';

/**
 * Closing account card: avatar with a drawn gradient ring, handle, invitation line and a
 * Follow button that the cursor presses → morphs to "Following ✓" with a particle burst.
 * `avatar` is a path in /public; when null a neutral monogram is shown instead.
 */
export const FollowCard: React.FC<{
  frame: number;
  from: number;
  clickAt: number;
  handle: string;
  avatar: string | null;
  invite: Word[];
  ringColors: string[];
  buttonColor?: string;
  y?: number;
}> = ({frame, from, clickAt, handle, avatar, invite, ringColors, buttonColor = '#0095F6', y = 940}) => {
  const t = useTheme();
  if (frame < from) return null;
  const card = sp(frame, from, S.soft);
  const av = sp(frame, from + 6, S.settle);
  const ring = prog(frame, from + 10, from + 40, E.emph);
  const btnIn = sp(frame, from + 30, S.pop);
  // button press + morph
  const press = frame >= clickAt - 3 && frame <= clickAt + 10 ? (frame < clickAt + 1 ? prog(frame, clickAt - 3, clickAt + 1, E.out) : 1 - prog(frame, clickAt + 1, clickAt + 10, E.out)) : 0;
  const morph = prog(frame, clickAt + 1, clickAt + 12, E.emph);
  const check = prog(frame, clickAt + 8, clickAt + 20, E.out);
  const burst = prog(frame, clickAt, clickAt + 36, E.out);
  const glow = Math.max(0, Math.sin(((frame - from - 40) / 30) * Math.PI * 1.2)) * (1 - morph) * prog(frame, from + 40, from + 50);

  const AV = 230;
  const RING = 266;
  const btnW = lerp(440, 470, morph);
  const btnY = 330;
  const mix = (a: number[], b: number[]) => `rgb(${a.map((v, i) => Math.round(lerp(v, b[i], morph))).join(',')})`;
  const blue = [0, 149, 246];
  const grey = [239, 239, 239];

  return (
    <div style={{position: 'absolute', left: 0, right: 0, top: y - 330, height: 760, opacity: Math.min(1, card * 1.3), transform: `translateY(${(1 - card) * 60}px) scale(${0.94 + card * 0.06})`}}>
      {/* soft brand aura behind the avatar */}
      <div style={{position: 'absolute', left: 540 - 260, top: -30, width: 520, height: 360, borderRadius: '50%', background: `radial-gradient(closest-side, ${ringColors[2]}33, transparent)`, filter: 'blur(30px)', opacity: av}} />
      {/* avatar + ring */}
      <div style={{position: 'absolute', left: 540 - RING / 2, top: 0, width: RING, height: RING, transform: `scale(${0.7 + av * 0.3})`, opacity: Math.min(1, av * 1.5)}}>
        <GradientRing size={RING} stroke={9} colors={ringColors} draw={ring} id="followRing" />
        <div style={{position: 'absolute', inset: (RING - AV) / 2, borderRadius: '50%', overflow: 'hidden', background: '#E9EBEF', boxShadow: '0 18px 40px -18px rgba(16,24,40,0.35)'}}>
          {avatar ? (
            <Img src={staticFile(avatar)} style={{width: '100%', height: '100%', objectFit: 'cover'}} />
          ) : (
            <div style={{width: '100%', height: '100%', display: 'flex', alignItems: 'center', justifyContent: 'center', background: 'linear-gradient(160deg, #F3F4F6, #DDE1E7)', fontFamily: t.fonts.latin, fontWeight: 500, fontSize: 96, color: t.ink.muted}}>
              {handle.replace('@', '').charAt(0).toUpperCase()}
            </div>
          )}
        </div>
      </div>
      {/* handle */}
      <LetterRise text={handle} frame={frame} start={from + 14} stagger={1.6} style={{position: 'absolute', left: 0, right: 0, top: 292, fontFamily: t.fonts.latin, fontWeight: 600, fontSize: 68, color: t.ink.strong, letterSpacing: '0.01em'}} />
      {/* invitation */}
      <div style={{position: 'absolute', left: 0, right: 0, top: 384}}>
        <WordReveal words={invite} frame={frame} start={from + 24} stagger={5} style={{fontFamily: t.fonts.arabic, fontWeight: 600, fontSize: 48, lineHeight: 1.5}} />
      </div>
      {/* follow button */}
      <div style={{position: 'absolute', left: 540, top: btnY + 180, transform: `translate(-50%, -50%) scale(${(0.7 + btnIn * 0.3) * (1 - press * 0.06)})`, opacity: Math.min(1, btnIn * 1.5)}}>
        {/* idle invitation pulse */}
        <div style={{position: 'absolute', inset: -10 - glow * 8, borderRadius: 34, border: `2px solid ${buttonColor}`, opacity: glow * 0.35}} />
        {/* particle burst */}
        {frame >= clickAt && burst < 1 && (
          <svg width={700} height={420} viewBox="-350 -210 700 420" style={{position: 'absolute', left: btnW / 2 - 350, top: 48 - 210, overflow: 'visible', pointerEvents: 'none'}}>
            {Array.from({length: 14}, (_, i) => {
              const a = (i / 14) * Math.PI * 2 + 0.2;
              const d = 60 + burst * (120 + (i % 3) * 36);
              const s = (1 - burst) * (i % 2 ? 1 : 0.7);
              const c = ringColors[i % ringColors.length];
              return (
                <path
                  key={i}
                  d="M0 6.5s-6.5-3.8-7.4-8.3A4.1 4.1 0 0 1 0-4.6a4.1 4.1 0 0 1 7.4 2.8C6.5 2.7 0 6.5 0 6.5z"
                  fill={c}
                  transform={`translate(${Math.cos(a) * d * 1.3} ${Math.sin(a) * d * 0.75 - burst * 30}) scale(${3.6 * s})`}
                />
              );
            })}
          </svg>
        )}
        <div
          style={{
            width: btnW,
            height: 96,
            borderRadius: 26,
            background: mix(blue, grey),
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            gap: 14,
            fontFamily: t.fonts.latin,
            fontWeight: 600,
            fontSize: 36,
            letterSpacing: '0.02em',
            boxShadow: `0 ${lerp(22, 6, morph)}px ${lerp(40, 14, morph)}px -${lerp(16, 8, morph)}px rgba(0,149,246,${lerp(0.6, 0.0, morph)}), 0 2px 6px rgba(16,24,40,0.10)`,
            position: 'relative',
            overflow: 'hidden',
          }}
        >
          <span style={{position: 'absolute', color: '#fff', opacity: 1 - morph, transform: `translateY(${-morph * 20}px)`}}>Follow</span>
          <span style={{display: 'flex', alignItems: 'center', gap: 12, color: t.ink.strong, opacity: morph, transform: `translateY(${(1 - morph) * 20}px)`}}>
            Following
            <svg width={30} height={30} viewBox="0 0 24 24">
              <path d="m5 12.5 4.5 4.5L19 7.5" fill="none" stroke={t.ink.strong} strokeWidth={2.6} strokeLinecap="round" strokeLinejoin="round" pathLength={1} strokeDasharray={`${check} 1`} />
            </svg>
          </span>
        </div>
      </div>
    </div>
  );
};
