import React from 'react';
import {AbsoluteFill, useCurrentFrame} from 'remotion';
import {E, S} from '../../theme/easings';
import {prog, sp} from '../../engine/anim';
import type {StageCtx, Word} from '../../engine/types';
import {useTheme} from '../../primitives/ThemeContext';
import {GradientGlow, gradientTextStyle} from '../../primitives/GradientElements';
import {LetterRise, WordReveal} from '../../primitives/AnimatedTypography';
import {FollowCard} from '../../primitives/FollowCard';
import {IG_GRADIENT, IG_LINEAR} from './InstagramIcon';
import {Art} from './Art';
import {Avatar, StoryRing} from './ui';
import {IcHeart, IcReels, Verified} from './icons';

export const SUBTITLE: Word[] = [{t: 'تجربة'}, {t: 'مختلفة'}, {t: 'لتطبيق'}, {t: 'إنستغرام', hl: 'brand'}];

/** Title block reused by the hook and the finale. */
const TitleBlock: React.FC<{frame: number; start: number; exitAt?: number; y: number; scale?: number}> = ({frame, start, exitAt, y, scale = 1}) => {
  const t = useTheme();
  const exit = exitAt === undefined ? 0 : prog(frame, exitAt, exitAt + 14, E.in);
  const rule = prog(frame, start + 22, start + 44, E.emph);
  return (
    <div style={{position: 'absolute', left: 0, right: 0, top: y, opacity: 1 - exit, transform: `translateY(${-exit * 24}px) scale(${scale})`, transformOrigin: '50% 0'}}>
      <LetterRise
        text="INSTAGRAM"
        frame={frame}
        start={start}
        stagger={1.8}
        style={{fontFamily: t.fonts.latin, fontWeight: 600, fontSize: 96, letterSpacing: '0.09em', color: t.ink.strong, lineHeight: 1, paddingLeft: '0.09em'}}
      />
      <WordReveal
        words={[{t: 'REDESIGN', hl: 'brand'}]}
        frame={frame}
        start={start + 14}
        dir="ltr"
        style={{marginTop: 18, fontFamily: t.fonts.latin, fontWeight: 500, fontSize: 34, letterSpacing: '0.62em', paddingLeft: '0.62em'}}
      />
      <div style={{margin: '34px auto 0', width: 140 * rule, height: 2, borderRadius: 1, backgroundImage: IG_LINEAR, opacity: 0.8}} />
      <WordReveal words={SUBTITLE} frame={frame} start={start + 26} stagger={5} style={{marginTop: 26, fontFamily: t.fonts.arabic, fontWeight: 600, fontSize: 48, lineHeight: 1.5}} />
    </div>
  );
};

/** SCENE 01 — Opening hook (icon itself is the engine's shared element). */
export const makeHook = (T: {appear: number; titles: number; exit: number}) => {
  const Hook: React.FC = () => {
    const frame = useCurrentFrame();
    const glow = Math.min(prog(frame, T.appear, T.appear + 40, E.out), 1 - prog(frame, T.exit - 4, T.exit + 18, E.in));
    return (
      <AbsoluteFill>
        <GradientGlow colors={IG_GRADIENT} size={820} x={540} y={790} intensity={glow * 0.62} spin={frame * 0.35} />
        <TitleBlock frame={frame} start={T.titles} exitAt={T.exit} y={1000} />
      </AbsoluteFill>
    );
  };
  return () => <Hook />;
};

/* ───────────────────────── SCENE 08 — Finale ───────────────────────── */

type CardSpec = {x: number; y: number; depth: number; rot: number; delay: number; node: React.ReactNode};

const card: React.CSSProperties = {background: '#fff', borderRadius: 28, boxShadow: '0 1px 2px rgba(16,24,40,0.06), 0 24px 48px -20px rgba(16,24,40,0.28)', fontFamily: '"IBM Plex Sans Arabic", "Jost", sans-serif'};

const cards = (): CardSpec[] => [
  {
    x: 64,
    y: 560,
    depth: 1,
    rot: -3,
    delay: 0,
    node: (
      <div style={{...card, padding: '22px 26px', display: 'flex', alignItems: 'center', gap: 18}}>
        <div style={{display: 'flex'}}>
          {(['dunes', 'mountains', 'aurora'] as const).map((a, i) => (
            <div key={a} style={{marginLeft: i ? -22 : 0, background: '#fff', borderRadius: '50%', padding: 3}}>
              <StoryRing size={74} art={a} seed={i + 4} id={`fc${i}`} />
            </div>
          ))}
        </div>
        <div>
          <div style={{fontFamily: '"Jost"', fontWeight: 600, fontSize: 26, color: '#101217'}}>Stories</div>
          <div style={{fontFamily: '"Jost"', fontWeight: 500, fontSize: 18, color: '#8B919D', letterSpacing: '0.06em'}}>3 NEW</div>
        </div>
      </div>
    ),
  },
  {
    x: 18,
    y: 930,
    depth: 0.85,
    rot: 2,
    delay: 8,
    node: (
      <div style={{...card, borderRadius: 999, padding: '14px 26px 14px 14px', display: 'flex', alignItems: 'center', gap: 14}}>
        <div style={{width: 52, height: 52, borderRadius: 26, background: '#FFE8EC', display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
          <IcHeart size={28} filled />
        </div>
        <div style={{fontFamily: '"Jost"', fontSize: 22, color: '#2B303B', whiteSpace: 'nowrap'}}>
          <b style={{fontWeight: 600}}>layla.frames</b> liked your reel
        </div>
      </div>
    ),
  },
  {
    x: 110,
    y: 1150,
    depth: 0.7,
    rot: -6,
    delay: 14,
    node: (
      <div style={{...card, width: 210, height: 262, overflow: 'hidden', position: 'relative', padding: 0}}>
        <Art variant="arches" seed={9} />
        <IcReels size={30} color="#fff" style={{position: 'absolute', right: 14, top: 14}} />
      </div>
    ),
  },
  {
    x: 770,
    y: 545,
    depth: 0.9,
    rot: 3,
    delay: 4,
    node: (
      <div style={{...card, padding: '22px 26px', width: 260}}>
        <div style={{display: 'flex', alignItems: 'center', gap: 14}}>
          <Avatar size={60} art="bloom" seed={3} />
          <div style={{fontFamily: '"Jost"', fontWeight: 600, fontSize: 22, display: 'flex', alignItems: 'center', gap: 6}}>
            noor.studio <Verified size={18} />
          </div>
        </div>
        <div style={{display: 'flex', gap: 22, marginTop: 16, fontFamily: '"Jost"'}}>
          <div>
            <div style={{fontWeight: 600, fontSize: 30, ...gradientTextStyle(IG_GRADIENT.slice(1), 90)}}>128K</div>
            <div style={{fontSize: 16, color: '#8B919D', letterSpacing: '0.08em'}}>FOLLOWERS</div>
          </div>
          <div>
            <div style={{fontWeight: 600, fontSize: 30, color: '#101217'}}>214</div>
            <div style={{fontSize: 16, color: '#8B919D', letterSpacing: '0.08em'}}>POSTS</div>
          </div>
        </div>
      </div>
    ),
  },
  {
    x: 800,
    y: 850,
    depth: 1.05,
    rot: 5,
    delay: 10,
    node: (
      <div style={{...card, width: 220, height: 380, overflow: 'hidden', position: 'relative', padding: 0, background: '#000'}}>
        <Art variant="aurora" seed={4} />
        <div style={{position: 'absolute', left: 18, bottom: 16, color: '#fff', fontFamily: '"Jost"', fontWeight: 600, fontSize: 22, display: 'flex', alignItems: 'center', gap: 8}}>
          <svg width={16} height={18} viewBox="0 0 10 12">
            <path d="M1 1v10l8-5z" fill="#fff" />
          </svg>
          1.2M
        </div>
      </div>
    ),
  },
  {
    x: 690,
    y: 1290,
    depth: 0.8,
    rot: -2,
    delay: 18,
    node: (
      <div style={{borderRadius: '30px 30px 8px 30px', padding: '20px 28px', backgroundImage: IG_LINEAR, color: '#fff', fontFamily: '"Jost"', fontSize: 23, fontWeight: 500, boxShadow: '0 24px 44px -18px rgba(150,47,191,0.55)', maxWidth: 330}}>
        Saw your new reel — stunning.
      </div>
    ),
  },
];

export const makeFinale = (T: {from: number; cardsOut: number; titles: number; titlesOut: number; follow: {from: number; click: number; handle: string; avatar: string | null; invite: Word[]}}) => (ctx: StageCtx) => {
  const f = ctx.frame;
  const specs = cards();
  return (
    <AbsoluteFill style={{pointerEvents: 'none'}}>
      {specs.map((s, i) => {
        const inP = sp(f, T.from + 18 + s.delay, S.soft);
        const out = prog(f, T.cardsOut + i * 2, T.cardsOut + 16 + i * 2, E.in);
        if (inP <= 0.001 || out >= 1) return null;
        const dx = s.x + 130 - 540;
        const dy = s.y + 100 - 1000;
        const len = Math.hypot(dx, dy) || 1;
        const pull = (1 - inP) * 90 - out * 70;
        const float = Math.sin((f / 30) * 1.1 + i * 1.3) * 7 * s.depth;
        const scale = (0.86 + inP * 0.14) * (0.92 + s.depth * 0.08);
        const blur = Math.max(0, (1 - s.depth) * 3) + (1 - inP) * 8;
        return (
          <div
            key={i}
            style={{
              position: 'absolute',
              left: s.x - (dx / len) * pull,
              top: s.y - (dy / len) * pull + float,
              transform: `rotate(${s.rot * inP}deg) scale(${scale})`,
              opacity: Math.min(1, inP * 1.4) * (1 - out),
              filter: `blur(${blur}px)`,
            }}
          >
            {s.node}
          </div>
        );
      })}
      <TitleBlockFinal frame={f} start={T.titles} exitAt={T.titlesOut} />
      <FollowCard frame={f} from={T.follow.from} clickAt={T.follow.click} handle={T.follow.handle} avatar={T.follow.avatar} invite={T.follow.invite} ringColors={IG_GRADIENT} y={1010} />
    </AbsoluteFill>
  );
};

const TitleBlockFinal: React.FC<{frame: number; start: number; exitAt: number}> = ({frame, start, exitAt}) => {
  if (frame < start || frame > exitAt + 16) return null;
  return <TitleBlock frame={frame} start={start} exitAt={exitAt} y={1088} scale={0.86} />;
};
