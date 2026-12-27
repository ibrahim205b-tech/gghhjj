import React, {useEffect, useState} from 'react';
import {
  AbsoluteFill, Img, OffthreadVideo, Sequence, staticFile, useCurrentFrame,
  interpolate, Easing, delayRender, continueRender, spring, useVideoConfig, random,
} from 'remotion';
import './fonts/brand.css';
import './fonts/menu.css';
import tl from './timeline.json';

const Y = '#FFC21A';
const R = '#E3141B';
const K = '#0E0E0E';
const GOLD = '#F2B53A';
const FPS = tl.fps;
const f = (s: number) => Math.round(s * FPS);
const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;
const outExpo = Easing.bezier(0.16, 1, 0.3, 1);

type Shot = (typeof tl.shots)[number] & {photo?: string; seg?: string; label?: string; cat?: string; sub?: string; n?: number};

const useFonts = () => {
  const [h] = useState(() => delayRender('fonts'));
  useEffect(() => {
    Promise.all(
      ['700 100px Marhey', '800 100px Alexandria', '600 100px Alexandria', '800 100px Montserrat'].map((x) =>
        document.fonts.load(x, 'الحجي مطعم ABC 0123'),
      ),
    ).then(() => continueRender(h));
  }, [h]);
};

/* ---------- reusable pieces ---------- */

const Video: React.FC<{seg: string; style?: React.CSSProperties}> = ({seg, style}) => (
  <OffthreadVideo src={staticFile(`seg/${seg}.mp4`)} muted style={{width: '100%', height: '100%', objectFit: 'cover', ...style}} />
);

const Flash: React.FC<{dur?: number}> = ({dur = 9}) => {
  const fr = useCurrentFrame();
  const o = interpolate(fr, [0, dur], [0.9, 0], {...clamp, easing: Easing.out(Easing.quad)});
  return <AbsoluteFill style={{background: 'radial-gradient(circle at 50% 45%, #fff6df 0%, #ffc85a 45%, #e07b12 100%)', opacity: o, mixBlendMode: 'screen'}} />;
};

/** entrance + camera move for a shot */
const useMove = (shot: Shot, dur: number) => {
  const fr = useCurrentFrame();
  let scale = 1.06;
  if (shot.fx === 'push' || shot.fx === 'cat' || shot.fx === 'hero') scale = interpolate(fr, [0, dur], [1.04, shot.fx === 'hero' ? 1.2 : 1.13]);
  if (shot.fx === 'pull') scale = interpolate(fr, [0, dur], [1.16, 1.05]);
  if (shot.fx === 'punch') scale = 1.05 + 0.25 * Math.exp(-fr / 4) + fr * 0.002;
  let tx = 0, blur = 0;
  if (shot.in === 'whip') {
    const p = interpolate(fr, [0, 7], [1, 0], {...clamp, easing: Easing.out(Easing.cubic)});
    tx = p * 35; blur = p * 26; scale += p * 0.08;
  }
  return {transform: `translateX(${tx}%) scale(${scale})`, filter: blur ? `blur(${blur}px)` : undefined};
};

const Label: React.FC<{text: string; dur: number}> = ({text, dur}) => {
  const fr = useCurrentFrame();
  const p = interpolate(fr, [3, 16], [0, 1], {...clamp, easing: outExpo});
  const o = interpolate(fr, [dur - 6, dur], [1, 0], clamp);
  return (
    <div style={{position: 'absolute', right: 90, bottom: 430, display: 'flex', alignItems: 'center', gap: 22, direction: 'rtl', opacity: o}}>
      <div style={{width: 90 * p, height: 5, background: Y, borderRadius: 3}} />
      <div style={{overflow: 'hidden', height: 150, paddingTop: 10}}>
        <div style={{fontFamily: 'Alexandria', fontWeight: 800, fontSize: 74, color: '#fff', transform: `translateY(${(1 - p) * 110}%)`, textShadow: '0 6px 30px rgba(0,0,0,.7)', lineHeight: '130px'}}>{text}</div>
      </div>
    </div>
  );
};

const CatTitle: React.FC<{shot: Shot; dur: number}> = ({shot, dur}) => {
  const fr = useCurrentFrame();
  const p = interpolate(fr, [2, 18], [0, 1], {...clamp, easing: outExpo});
  const p2 = interpolate(fr, [8, 22], [0, 1], {...clamp, easing: outExpo});
  const o = interpolate(fr, [dur - 5, dur], [1, 0], clamp);
  return (
    <>
      <AbsoluteFill style={{background: 'linear-gradient(180deg, rgba(0,0,0,.55) 0%, rgba(0,0,0,0) 22%, rgba(0,0,0,0) 48%, rgba(8,4,0,.88) 82%)'}} />
      <div style={{position: 'absolute', top: 170, left: 0, right: 0, textAlign: 'center', fontFamily: 'Montserrat', fontWeight: 800, fontSize: 30, letterSpacing: 14, color: 'rgba(255,255,255,.85)', opacity: o}}>
        <span style={{color: Y}}>0{shot.n}</span> / 05
      </div>
      <div style={{position: 'absolute', left: 0, right: 0, bottom: 520, textAlign: 'center', direction: 'rtl', opacity: o}}>
        <div style={{display: 'inline-block', clipPath: `inset(-40% ${0}% -40% ${(1 - p) * 100}%)`}}>
          <div style={{fontFamily: 'Marhey', fontWeight: 700, fontSize: 196, lineHeight: 1.15, color: '#fff', textShadow: '0 10px 40px rgba(0,0,0,.55)', transform: `translateY(${(1 - p) * 40}px)`}}>{shot.cat}</div>
        </div>
        <div style={{marginTop: 18, opacity: p2, transform: `translateY(${(1 - p2) * 20}px)`}}>
          <span style={{display: 'inline-block', fontFamily: 'Montserrat', fontWeight: 800, fontSize: 30, letterSpacing: 12, color: K, background: Y, padding: '12px 20px 12px 32px', borderRadius: 999, direction: 'ltr'}}>{shot.sub}</span>
        </div>
      </div>
    </>
  );
};

/* ---------- one shot ---------- */

const ShotView: React.FC<{shot: Shot; dur: number}> = ({shot, dur}) => {
  const move = useMove(shot, dur);
  const fr = useCurrentFrame();
  let body: React.ReactNode;

  if (shot.fx === 'window') {
    const wp = interpolate(fr, [0, 10], [0.85, 1], {...clamp, easing: outExpo});
    body = (
      <AbsoluteFill style={{background: K}}>
        <Video seg={shot.seg!} style={{transform: 'scale(1.25)', filter: 'blur(38px) brightness(.38) saturate(1.2)'}} />
        <div style={{position: 'absolute', left: 0, right: 0, top: (1920 - 608) / 2, height: 608, transform: `scale(${wp})`}}>
          <Video seg={shot.seg!} style={{transform: `scale(${interpolate(fr, [0, dur], [1.0, 1.08])})`}} />
          <div style={{position: 'absolute', left: 60, right: 60, top: -26, height: 3, background: `linear-gradient(90deg, transparent, ${GOLD}, transparent)`}} />
          <div style={{position: 'absolute', left: 60, right: 60, bottom: -26, height: 3, background: `linear-gradient(90deg, transparent, ${GOLD}, transparent)`}} />
        </div>
      </AbsoluteFill>
    );
  } else if (shot.fx === 'catphoto') {
    const z = interpolate(fr, [0, dur], [1.02, 1.12]);
    body = (
      <AbsoluteFill style={{background: K}}>
        <Img src={staticFile(`brand/${shot.photo}`)} style={{width: '100%', height: '100%', objectFit: 'cover', transform: 'scale(1.3)', filter: 'blur(40px) brightness(.45)'}} />
        <div style={{position: 'absolute', left: 60, right: 60, top: 300, height: 960, borderRadius: 36, overflow: 'hidden', boxShadow: '0 40px 90px rgba(0,0,0,.6)', ...move}}>
          <Img src={staticFile(`brand/${shot.photo}`)} style={{width: '100%', height: '100%', objectFit: 'cover', transform: `scale(${z})`}} />
        </div>
      </AbsoluteFill>
    );
  } else {
    body = (
      <AbsoluteFill style={{overflow: 'hidden'}}>
        <AbsoluteFill style={move}><Video seg={shot.seg!} /></AbsoluteFill>
      </AbsoluteFill>
    );
  }

  return (
    <AbsoluteFill>
      {body}
      {shot.fx === 'hero' && (
        <AbsoluteFill style={{background: 'radial-gradient(circle at 50% 55%, rgba(255,190,80,0) 30%, rgba(20,8,0,.75) 100%)', opacity: interpolate(fr, [0, dur], [0.4, 1])}} />
      )}
      {shot.fx === 'hero' && <AbsoluteFill style={{background: '#070402', opacity: interpolate(fr, [dur - 14, dur], [0, 1], clamp)}} />}
      {(shot.fx === 'cat' || shot.fx === 'catphoto') && <CatTitle shot={shot} dur={dur} />}
      {shot.label && <Label text={shot.label} dur={dur} />}
      {shot.in === 'flash' && <Flash />}
    </AbsoluteFill>
  );
};

/* ---------- brand reveal ---------- */

const Particles: React.FC = () => {
  const fr = useCurrentFrame();
  return (
    <AbsoluteFill>
      {Array.from({length: 46}).map((_, i) => {
        const x = random(`x${i}`) * 1080;
        const sp = 1.2 + random(`s${i}`) * 3;
        const y = 1920 - ((random(`y${i}`) * 1920 + fr * sp * 2.2) % 2100);
        const s = 3 + random(`r${i}`) * 7;
        const o = 0.25 + random(`o${i}`) * 0.6;
        return <div key={i} style={{position: 'absolute', left: x + Math.sin((fr + i * 20) / 25) * 14, top: y, width: s, height: s, borderRadius: '50%', background: '#ffcf6a', opacity: o, boxShadow: '0 0 12px 3px rgba(255,170,40,.7)'}} />;
      })}
    </AbsoluteFill>
  );
};

const Brand: React.FC = () => {
  const fr = useCurrentFrame();
  const {fps} = useVideoConfig();
  const sp = spring({frame: fr - 4, fps, config: {damping: 14, stiffness: 90, mass: 1}});
  const logoS = interpolate(sp, [0, 1], [0.55, 1]);
  const logoO = interpolate(fr, [4, 16], [0, 1], clamp);
  const sweep = interpolate(fr, [20, 50], [-120, 220], clamp);
  const glow = interpolate(fr, [0, 40], [0, 1], clamp);
  const t1 = interpolate(fr, [22, 40], [0, 1], {...clamp, easing: outExpo});
  const t2 = interpolate(fr, [34, 52], [0, 1], {...clamp, easing: outExpo});
  const cta = f(48.0 - tl.brandStart);
  const t3 = interpolate(fr, [cta, cta + 16], [0, 1], {...clamp, easing: outExpo});
  const t4 = interpolate(fr, [cta + 10, cta + 26], [0, 1], {...clamp, easing: outExpo});
  const breathe = 1 + Math.sin(fr / 18) * 0.008;
  return (
    <AbsoluteFill style={{background: 'radial-gradient(circle at 50% 38%, #3a1d05 0%, #160a02 45%, #050302 100%)'}}>
      <AbsoluteFill style={{top: 700, opacity: 0.55, mixBlendMode: 'screen'}}>
        <Video seg="fx_flame" style={{transform: 'scale(1.15)'}} />
      </AbsoluteFill>
      <AbsoluteFill style={{opacity: 0.4, mixBlendMode: 'screen'}}><Video seg="fx_smoke" /></AbsoluteFill>
      <Particles />
      {/* halo */}
      <div style={{position: 'absolute', left: 540 - 520, top: 660 - 520, width: 1040, height: 1040, borderRadius: '50%', background: 'radial-gradient(circle, rgba(255,194,26,.45) 0%, rgba(255,150,20,.12) 45%, transparent 70%)', opacity: glow, transform: `scale(${breathe})`}} />
      {/* logo */}
      <div style={{position: 'absolute', left: 540 - 300, top: 660 - 300, width: 600, height: 600, transform: `scale(${logoS * breathe})`, opacity: logoO}}>
        <div style={{position: 'absolute', inset: -14, borderRadius: '50%', border: `4px solid ${GOLD}`, boxShadow: '0 0 60px 10px rgba(255,180,40,.45)'}} />
        <Img src={staticFile('brand/alhajji_logo_clean.png')} style={{width: 600, height: 600, borderRadius: '50%', boxShadow: '0 30px 80px rgba(0,0,0,.6)'}} />
        <div style={{position: 'absolute', inset: 0, borderRadius: '50%', overflow: 'hidden', mixBlendMode: 'screen'}}>
          <div style={{position: 'absolute', top: -100, bottom: -100, width: 160, left: `${sweep}%`, transform: 'rotate(20deg)', background: 'linear-gradient(90deg, transparent, rgba(255,240,200,.75), transparent)'}} />
        </div>
      </div>
      {/* name + tagline */}
      <div style={{position: 'absolute', left: 0, right: 0, top: 1030, textAlign: 'center', direction: 'rtl'}}>
        <div style={{display: 'inline-block', clipPath: `inset(-40% 0% -40% ${(1 - t1) * 100}%)`}}>
          <div style={{fontFamily: 'Marhey', fontWeight: 700, fontSize: 168, lineHeight: 1.2, color: '#fff', textShadow: '0 8px 40px rgba(0,0,0,.6)'}}>مطعم الحجي</div>
        </div>
        <div style={{marginTop: 10, opacity: t2, transform: `translateY(${(1 - t2) * 24}px)`, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 24}}>
          <div style={{width: 70, height: 3, background: GOLD}} />
          <div style={{fontFamily: 'Alexandria', fontWeight: 600, fontSize: 54, color: GOLD}}>الطعم اللي يستاهل ترجعله</div>
          <div style={{width: 70, height: 3, background: GOLD}} />
        </div>
      </div>
      {/* call to action */}
      <div style={{position: 'absolute', left: 0, right: 0, top: 1395, textAlign: 'center', direction: 'rtl'}}>
        <div style={{fontFamily: 'Alexandria', fontWeight: 800, fontSize: 60, color: '#fff', opacity: t3, transform: `translateY(${(1 - t3) * 26}px)`}}>
          اطلب هسه<span style={{color: Y}}>...</span> وخلي الباقي علينا
        </div>
        <div style={{marginTop: 34, opacity: t4, transform: `scale(${0.9 + 0.1 * t4})`}}>
          <span style={{display: 'inline-flex', alignItems: 'center', gap: 22, background: Y, borderRadius: 999, padding: '14px 46px 14px 16px', direction: 'ltr', boxShadow: '0 20px 50px rgba(255,170,20,.35)'}}>
            <span style={{width: 78, height: 78, borderRadius: '50%', background: K, display: 'grid', placeItems: 'center'}}>
              <svg viewBox="0 0 24 24" width="40" height="40" fill={Y}><path d="M6.6 10.8a15.1 15.1 0 0 0 6.6 6.6l2.2-2.2a1 1 0 0 1 1-.25c1.1.37 2.3.57 3.6.57a1 1 0 0 1 1 1V20a1 1 0 0 1-1 1A17 17 0 0 1 3 4a1 1 0 0 1 1-1h3.5a1 1 0 0 1 1 1c0 1.25.2 2.45.57 3.57a1 1 0 0 1-.25 1z" /></svg>
            </span>
            <span style={{fontFamily: 'Montserrat', fontWeight: 800, fontSize: 64, color: K, letterSpacing: 2}}>07700240001</span>
          </span>
        </div>
      </div>
    </AbsoluteFill>
  );
};

/* ---------- finishing layers ---------- */

const Finish: React.FC = () => {
  const fr = useCurrentFrame();
  const ox = Math.floor(random(`gx${fr}`) * 540), oy = Math.floor(random(`gy${fr}`) * 960);
  return (
    <>
      <AbsoluteFill style={{background: 'linear-gradient(180deg, rgba(255,170,60,.10), rgba(255,120,20,.08))', mixBlendMode: 'soft-light'}} />
      <AbsoluteFill style={{background: 'radial-gradient(ellipse at 50% 50%, transparent 55%, rgba(0,0,0,.55) 100%)'}} />
      <AbsoluteFill style={{backgroundImage: `url(${staticFile('brand/grain.png')})`, backgroundPosition: `${ox}px ${oy}px`, opacity: 0.07, mixBlendMode: 'overlay'}} />
    </>
  );
};

export const AlHajjiAd: React.FC = () => {
  useFonts();
  return (
    <AbsoluteFill style={{background: K}}>
      {(tl.shots as Shot[]).map((s, i) => {
        const from = f(s.start), dur = f(s.end) - f(s.start);
        return (
          <Sequence key={i} from={from} durationInFrames={dur} premountFor={15}>
            <ShotView shot={s} dur={dur} />
          </Sequence>
        );
      })}
      <Sequence from={f(tl.brandStart)}>
        <Brand />
      </Sequence>
      <Finish />
    </AbsoluteFill>
  );
};
