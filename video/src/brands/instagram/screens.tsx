import React from 'react';
import {useCurrentFrame} from 'remotion';
import {Art, ArtVariant} from './Art';
import {IG_GRADIENT, IG_LINEAR, InstagramIcon} from './InstagramIcon';
import {IcCamera, IcChevron, IcClose, IcComment, IcGrid, IcHeart, IcMenu, IcMore, IcMusic, IcPersonAdd, IcPin, IcPlus, IcReels, IcSearch, IcSend, IcTag, Verified} from './icons';
import {ACCOUNTS, Avatar, fmt, LikeBurst, LikeHeart, LINE, MUTED, Post, PostData, StoryRing, TabBar, UI_FONT} from './ui';
import {E, S} from '../../theme/easings';
import {Key, keys, prog, sp, tween} from '../../engine/anim';
import type {Rect} from '../../engine/stage';
import {SCREEN_H, SCREEN_W} from '../../engine/stage';
import {gradientTextStyle} from '../../primitives/GradientElements';
import {TypeOn} from '../../primitives/AnimatedTypography';

/** Absolute frame inside a screen sequence. */
const useAbs = (start: number) => useCurrentFrame() + start;
const base: React.CSSProperties = {position: 'absolute', inset: 0, width: SCREEN_W, height: SCREEN_H, overflow: 'hidden', fontFamily: UI_FONT};

/* ───────────────────────── Splash ───────────────────────── */
export const SplashScreen: React.FC<{start: number}> = ({start}) => {
  const f = useAbs(start);
  const s = sp(f, start + 6, S.soft);
  return (
    <div style={{...base, background: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
      <div style={{transform: `scale(${0.85 + s * 0.15})`, opacity: s}}>
        <InstagramIcon size={92} shadow={false} />
      </div>
    </div>
  );
};

/* ───────────────────────── Feed ───────────────────────── */
export const FEED = {
  storiesTop: 98,
  bubble: (i: number): Rect => ({x: 13 + i * 80, y: 104, w: 66, h: 66}),
  firstImage: {x: 0, y: 98 + 116 + 54, w: 393, h: 491} as Rect,
};

const FEED_POSTS: PostData[] = [
  {user: 'layla.frames', avatar: 'dunes', avatarSeed: 5, location: 'Wadi Rum', art: 'dunes', artSeed: 5, likes: 2481, caption: 'Golden hour over the dunes. Some evenings feel like a painting.', comments: 86, time: '2 hours ago', verified: true},
  {user: 'omar.builds', avatar: 'bauhaus', avatarSeed: 2, location: 'Studio 04', art: 'bauhaus', artSeed: 2, likes: 918, caption: 'Shape study no. 12 — primary colours only.', comments: 31, time: '5 hours ago'},
  {user: 'sara.travels', avatar: 'mountains', avatarSeed: 7, art: 'mountains', artSeed: 7, likes: 5302, caption: 'Above the clouds, finally.', comments: 204, time: '8 hours ago'},
];

export const FeedScreen: React.FC<{start: number; scroll: Key[]; likeAt?: number; likeIndex?: number; pressBubble?: number; pressIndex?: number}> = ({start, scroll, likeAt, likeIndex = 0, pressBubble, pressIndex = 1}) => {
  const f = useAbs(start);
  const y = keys(f, scroll);
  const press = pressBubble === undefined ? 0 : Math.min(prog(f, pressBubble - 4, pressBubble, E.out), 1 - prog(f, pressBubble + 2, pressBubble + 10, E.out));
  return (
    <div style={{...base, background: '#fff'}}>
      <div style={{position: 'absolute', top: FEED.storiesTop, left: 0, width: SCREEN_W, transform: `translateY(${-y}px)`}}>
        {/* stories row */}
        <div style={{height: 108, display: 'flex', gap: 8, padding: '6px 10px 0'}}>
          {['Your story', ...ACCOUNTS.slice(1, 6).map((a) => a.user)].map((u, i) => {
            const a = i === 0 ? ACCOUNTS[0] : ACCOUNTS[i];
            return (
              <div key={u} style={{width: 72, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 5, flex: 'none'}}>
                <div style={{position: 'relative', transform: `scale(${i === pressIndex ? 1 - press * 0.08 : 1})`}}>
                  <StoryRing size={66} art={a.art} seed={a.seed} seen={i === 0} id={`fs${i}`} />
                  {i === 0 && (
                    <div style={{position: 'absolute', right: -1, bottom: -1, width: 22, height: 22, borderRadius: 11, background: '#0095F6', border: '3px solid #fff', display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
                      <svg width={10} height={10} viewBox="0 0 10 10">
                        <path d="M5 1v8M1 5h8" stroke="#fff" strokeWidth={2} strokeLinecap="round" />
                      </svg>
                    </div>
                  )}
                </div>
                <div style={{fontSize: 11.5, color: i === 0 ? MUTED : '#262626', maxWidth: 72, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap'}}>{u}</div>
              </div>
            );
          })}
        </div>
        <div style={{height: 0.5, background: LINE, marginTop: 8}} />
        {FEED_POSTS.map((p, i) => (
          <div key={p.user} style={{marginBottom: 14}}>
            <Post p={p} frame={f} likeAt={i === likeIndex ? likeAt : undefined} />
          </div>
        ))}
      </div>
      {/* header */}
      <div style={{position: 'absolute', top: 0, left: 0, right: 0, height: 98, background: '#fff', zIndex: 10}}>
        <div style={{position: 'absolute', top: 58, left: 16, fontFamily: '"Jost", sans-serif', fontWeight: 600, fontSize: 27, letterSpacing: '-0.01em'}}>Instagram</div>
        <div style={{position: 'absolute', top: 62, right: 16, display: 'flex', gap: 20}}>
          <IcHeart size={25} />
          <IcSend size={24} />
        </div>
      </div>
      <TabBar active="home" />
    </div>
  );
};

/* ───────────────────────── Story ───────────────────────── */
export const STORY = {progress: {x: 8, y: 52, w: 377, h: 40} as Rect};

export const StoryScreen: React.FC<{
  start: number;
  user: string;
  art: ArtVariant;
  seed: number;
  avatar?: ArtVariant;
  segments: number;
  index: number;
  play: [number, number];
  sticker?: {text: string; at: number};
}> = ({start, user, art, seed, avatar, segments, index, play, sticker}) => {
  const f = useAbs(start);
  const fill = prog(f, play[0], play[1], E.linear);
  const kb = tween(f, play[0] - 20, play[1] + 30, 1.02, 1.1, E.linear);
  const st = sticker ? sp(f, sticker.at, S.pop) : 0;
  return (
    <div style={{...base, background: '#000'}}>
      <div style={{position: 'absolute', left: 0, top: 48, width: SCREEN_W, height: 699, borderRadius: 12, overflow: 'hidden'}}>
        <div style={{position: 'absolute', inset: 0, transform: `scale(${kb})`}}>
          <Art variant={art} seed={seed} t={(f - start) / 30} />
        </div>
        <div style={{position: 'absolute', left: 0, right: 0, top: 0, height: 120, background: 'linear-gradient(rgba(0,0,0,0.35), rgba(0,0,0,0))'}} />
        {sticker && (
          <div
            style={{
              position: 'absolute',
              left: '50%',
              top: 420,
              transform: `translate(-50%, -50%) rotate(${-4 + (1 - st) * -10}deg) scale(${st})`,
              background: '#fff',
              borderRadius: 10,
              padding: '9px 14px',
              display: 'flex',
              alignItems: 'center',
              gap: 6,
              boxShadow: '0 6px 18px rgba(0,0,0,0.25)',
            }}
          >
            <IcPin size={20} color="#D62976" sw={2.4} />
            <span style={{fontFamily: '"Jost", sans-serif', fontWeight: 700, fontSize: 19, letterSpacing: '0.04em', ...gradientTextStyle(IG_GRADIENT.slice(1), 90)}}>{sticker.text}</span>
          </div>
        )}
      </div>
      {/* progress */}
      <div style={{position: 'absolute', top: 56, left: 8, right: 8, display: 'flex', gap: 4, zIndex: 5}}>
        {Array.from({length: segments}, (_, i) => (
          <div key={i} style={{flex: 1, height: 2.5, borderRadius: 2, background: 'rgba(255,255,255,0.35)', overflow: 'hidden'}}>
            <div style={{height: '100%', width: `${(i < index ? 1 : i === index ? fill : 0) * 100}%`, background: '#fff'}} />
          </div>
        ))}
      </div>
      <div style={{position: 'absolute', top: 68, left: 12, right: 12, display: 'flex', alignItems: 'center', gap: 9, zIndex: 5, color: '#fff'}}>
        <Avatar size={32} art={avatar ?? art} seed={seed} />
        <span style={{fontWeight: 600, fontSize: 13.5}}>{user}</span>
        <span style={{fontSize: 13, opacity: 0.7}}>2h</span>
        <div style={{flex: 1}} />
        <IcMore size={22} color="#fff" />
        <IcClose size={24} color="#fff" />
      </div>
      <div style={{position: 'absolute', left: 12, right: 12, top: 760, display: 'flex', alignItems: 'center', gap: 14}}>
        <div style={{flex: 1, height: 44, borderRadius: 22, border: '1px solid rgba(255,255,255,0.45)', color: 'rgba(255,255,255,0.85)', fontSize: 14, display: 'flex', alignItems: 'center', padding: '0 18px'}}>Send message</div>
        <IcHeart size={26} color="#fff" />
        <IcSend size={25} color="#fff" />
      </div>
    </div>
  );
};

/* ───────────────────────── Reels ───────────────────────── */
export const REELS = {
  heart: {x: 365, y: 496},
  comment: {x: 365, y: 566},
  share: {x: 365, y: 636},
  video: {x: 0, y: 0, w: 393, h: 769} as Rect,
};

export const ReelsScreen: React.FC<{start: number; likeAt?: number; art?: ArtVariant}> = ({start, likeAt, art = 'aurora'}) => {
  const f = useAbs(start);
  const t = (f - start) / 30;
  const liked = likeAt !== undefined && f >= likeAt;
  const marquee = ((f - start) * 0.9) % 260;
  const col = (icon: React.ReactNode, label: string, y: number) => (
    <div style={{position: 'absolute', left: REELS.heart.x - 30, width: 60, top: y - 14, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 4, color: '#fff', fontSize: 12.5, fontWeight: 500}}>
      {icon}
      <span>{label}</span>
    </div>
  );
  return (
    <div style={{...base, background: '#000'}}>
      <div style={{position: 'absolute', left: 0, top: 0, width: SCREEN_W, height: 769, overflow: 'hidden'}}>
        <div style={{position: 'absolute', inset: 0, transform: `scale(${1.06 - t * 0.004})`}}>
          <Art variant={art} seed={4} t={t} />
        </div>
        <LikeBurst frame={f} at={likeAt ?? 1e9} size={110} />
        <div style={{position: 'absolute', left: 0, right: 0, bottom: 0, height: 300, background: 'linear-gradient(rgba(0,0,0,0), rgba(0,0,0,0.55))'}} />
        <div style={{position: 'absolute', left: 0, right: 0, top: 0, height: 120, background: 'linear-gradient(rgba(0,0,0,0.35), rgba(0,0,0,0))'}} />
      </div>
      <div style={{position: 'absolute', top: 58, left: 16, right: 16, display: 'flex', alignItems: 'center', color: '#fff'}}>
        <span style={{fontWeight: 700, fontSize: 22}}>Reels</span>
        <IcChevron size={20} color="#fff" style={{marginLeft: 4}} />
        <div style={{flex: 1}} />
        <IcCamera size={26} color="#fff" />
      </div>
      {col(<LikeHeart frame={f} at={likeAt} size={30} color="#fff" />, liked ? '24.7K' : '24.6K', REELS.heart.y)}
      {col(<IcComment size={29} color="#fff" />, '318', REELS.comment.y)}
      {col(<IcSend size={28} color="#fff" />, '1,204', REELS.share.y)}
      {col(<IcMore size={26} color="#fff" />, '', 700)}
      <div style={{position: 'absolute', left: REELS.heart.x - 15, top: 728, width: 30, height: 30, borderRadius: 8, border: '2px solid #fff', overflow: 'hidden'}}>
        <Art variant="bloom" seed={3} />
      </div>
      {/* meta */}
      <div style={{position: 'absolute', left: 14, right: 84, top: 640, color: '#fff'}}>
        <div style={{display: 'flex', alignItems: 'center', gap: 9}}>
          <Avatar size={32} art="aurora" seed={4} />
          <span style={{fontWeight: 600, fontSize: 14}}>maya.lens</span>
          <div style={{border: '1px solid rgba(255,255,255,0.7)', borderRadius: 8, padding: '3px 10px', fontSize: 13, fontWeight: 600}}>Follow</div>
        </div>
        <div style={{fontSize: 13.5, marginTop: 10, lineHeight: 1.4}}>Northern lights, real time. No filters needed.</div>
        <div style={{display: 'flex', alignItems: 'center', gap: 6, marginTop: 8, fontSize: 12.5, overflow: 'hidden', width: 200}}>
          <IcMusic size={14} color="#fff" sw={2.2} />
          <div style={{whiteSpace: 'nowrap', transform: `translateX(${-marquee}px)`}}>Original audio · maya.lens &nbsp;&nbsp;&nbsp; Original audio · maya.lens &nbsp;&nbsp;&nbsp; Original audio · maya.lens</div>
        </div>
      </div>
      <div style={{position: 'absolute', left: 0, top: 767, height: 2, width: `${Math.min(1, t / 9) * 100}%`, background: 'rgba(255,255,255,0.9)'}} />
      <TabBar active="reels" dark />
    </div>
  );
};

/* ───────────────────────── Explore ───────────────────────── */
const COL = (SCREEN_W - 2) / 3;
const GRID_TOP = 104;
type Tile = {c: number; r: number; span: number; art: ArtVariant; seed: number; reel?: boolean};
const TILES: Tile[] = [
  {c: 0, r: 0, span: 2, art: 'aurora', seed: 11, reel: true},
  {c: 1, r: 0, span: 1, art: 'terrace', seed: 3},
  {c: 2, r: 0, span: 1, art: 'city', seed: 8},
  {c: 1, r: 1, span: 1, art: 'forest', seed: 4},
  {c: 2, r: 1, span: 1, art: 'bauhaus', seed: 5},
  {c: 0, r: 2, span: 1, art: 'ocean', seed: 2},
  {c: 1, r: 2, span: 1, art: 'arches', seed: 9},
  {c: 2, r: 2, span: 1, art: 'mountains', seed: 6},
  {c: 0, r: 3, span: 1, art: 'bloom', seed: 7},
  {c: 1, r: 3, span: 1, art: 'dunes', seed: 1},
  {c: 2, r: 3, span: 2, art: 'city', seed: 13, reel: true},
  {c: 0, r: 4, span: 1, art: 'forest', seed: 12},
  {c: 1, r: 4, span: 1, art: 'bauhaus', seed: 14},
  {c: 0, r: 5, span: 1, art: 'terrace', seed: 15},
  {c: 1, r: 5, span: 1, art: 'aurora', seed: 16},
  {c: 2, r: 5, span: 1, art: 'arches', seed: 17},
];
export const tileRect = (c: number, r: number, span = 1): Rect => ({x: c * (COL + 1), y: GRID_TOP + r * (COL + 1), w: COL, h: span * COL + (span - 1)});
export const EXPLORE = {selected: tileRect(1, 2), cluster: {x: 0, y: GRID_TOP + 2 * (COL + 1) - 40, w: 393, h: COL * 2 + 80} as Rect};

export const ExploreScreen: React.FC<{start: number; typeAt: number; query: string; revealAt: number; pressAt?: number}> = ({start, typeAt, query, revealAt, pressAt}) => {
  const f = useAbs(start);
  const press = pressAt === undefined ? 0 : Math.min(prog(f, pressAt - 4, pressAt, E.out), 1 - prog(f, pressAt + 2, pressAt + 10, E.out));
  return (
    <div style={{...base, background: '#fff'}}>
      <div style={{position: 'absolute', top: 56, left: 14, right: 14, height: 38, borderRadius: 10, background: '#EFEFEF', display: 'flex', alignItems: 'center', gap: 8, padding: '0 12px', fontSize: 15}}>
        <IcSearch size={17} color={MUTED} sw={2.2} />
        {f < typeAt ? <span style={{color: MUTED}}>Search</span> : <TypeOn text={query} frame={f} start={typeAt} cps={16} caretColor="#0095F6" style={{color: '#000'}} />}
      </div>
      {TILES.map((tl, i) => {
        const r = tileRect(tl.c, tl.r, tl.span);
        const d = revealAt + (tl.c + tl.r) * 2.2;
        const p = prog(f, d, d + 14, E.out);
        const sel = tl.c === 1 && tl.r === 2;
        return (
          <div
            key={i}
            style={{
              position: 'absolute',
              left: r.x,
              top: r.y,
              width: r.w,
              height: r.h,
              overflow: 'hidden',
              background: '#eee',
              opacity: p,
              transform: `scale(${(0.94 + p * 0.06) * (sel ? 1 - press * 0.05 : 1)})`,
            }}
          >
            <Art variant={tl.art} seed={tl.seed} t={tl.reel ? (f - start) / 30 : 0} />
            {tl.reel && <IcReels size={18} color="#fff" style={{position: 'absolute', right: 7, top: 7, filter: 'drop-shadow(0 1px 2px rgba(0,0,0,0.4))'}} />}
          </div>
        );
      })}
      <TabBar active="search" />
    </div>
  );
};

/* ───────────────────────── Post detail (from Explore) ───────────────────────── */
export const PostDetailScreen: React.FC<{start: number; likeAt?: number}> = ({start, likeAt}) => {
  const f = useAbs(start);
  const p: PostData = {user: 'yusuf.design', avatar: 'arches', avatarSeed: 9, location: 'Old Town', art: 'arches', artSeed: 9, likes: 12840, caption: 'Light, shadow, repeat. A study of arches at noon.', comments: 412, time: '1 day ago', verified: true};
  return (
    <div style={{...base, background: '#fff'}}>
      <div style={{position: 'absolute', top: 54, left: 0, right: 0, height: 44, display: 'flex', alignItems: 'center', padding: '0 12px', gap: 10}}>
        <IcChevron dir="left" size={26} />
        <span style={{fontWeight: 700, fontSize: 17}}>Explore</span>
      </div>
      <div style={{position: 'absolute', top: 98, left: 0}}>
        <Post p={p} frame={f} likeAt={likeAt} />
      </div>
      <TabBar active="search" />
    </div>
  );
};

/* ───────────────────────── Profile ───────────────────────── */
export const PROFILE = {
  header: {x: 0, y: 96, w: 393, h: 200} as Rect,
  tabs: {grid: {x: 65, y: 470}, reels: {x: 196, y: 470}, tagged: {x: 327, y: 470}},
  gridTop: 492,
};

const countFmt = (v: number) => (v >= 10000 ? `${Math.round(v / 1000)}K` : v >= 1000 ? `${(v / 1000).toFixed(1)}K` : `${Math.round(v)}`);

export const ProfileScreen: React.FC<{start: number; enterAt: number; tabAt?: number}> = ({start, enterAt, tabAt}) => {
  const f = useAbs(start);
  const av = sp(f, enterAt, S.soft);
  const ring = prog(f, enterAt + 4, enterAt + 26, E.emph);
  const count = prog(f, enterAt + 10, enterAt + 46, E.out);
  const tabP = tabAt === undefined ? 0 : prog(f, tabAt, tabAt + 14, E.emph);
  const stat = (v: string, l: string, i: number) => {
    const p = prog(f, enterAt + 8 + i * 3, enterAt + 22 + i * 3, E.out);
    return (
      <div style={{textAlign: 'center', width: 82, opacity: p, transform: `translateY(${(1 - p) * 8}px)`}}>
        <div style={{fontWeight: 700, fontSize: 17}}>{v}</div>
        <div style={{fontSize: 13}}>{l}</div>
      </div>
    );
  };
  const line = (i: number, node: React.ReactNode) => {
    const p = prog(f, enterAt + 16 + i * 3, enterAt + 30 + i * 3, E.out);
    return <div style={{opacity: p, transform: `translateY(${(1 - p) * 6}px)`}}>{node}</div>;
  };
  const grid = (kind: 'grid' | 'reels', offset: number, opacity: number) => {
    const items = kind === 'grid' ? ['bloom', 'dunes', 'aurora', 'arches', 'terrace', 'bauhaus', 'ocean', 'forest', 'city'] : ['aurora', 'bloom', 'ocean', 'city', 'mountains', 'terrace'];
    const h = kind === 'grid' ? COL : COL * 1.78;
    return (
      <div style={{position: 'absolute', top: PROFILE.gridTop, left: 0, width: SCREEN_W, transform: `translateX(${offset}px)`, opacity}}>
        {items.map((a, i) => {
          const c = i % 3;
          const r = Math.floor(i / 3);
          const d = enterAt + 30 + (c + r) * 2.5;
          const p = kind === 'grid' ? prog(f, d, d + 14, E.out) : 1;
          return (
            <div key={i} style={{position: 'absolute', left: c * (COL + 1), top: r * (h + 1), width: COL, height: h, overflow: 'hidden', opacity: p, transform: `scale(${0.94 + p * 0.06})`}}>
              <Art variant={a as ArtVariant} seed={20 + i} t={kind === 'reels' ? (f - start) / 30 : 0} />
              {kind === 'reels' && (
                <div style={{position: 'absolute', left: 8, bottom: 6, color: '#fff', fontSize: 12, fontWeight: 600, display: 'flex', alignItems: 'center', gap: 4, textShadow: '0 1px 3px rgba(0,0,0,0.5)'}}>
                  <svg width={10} height={12} viewBox="0 0 10 12">
                    <path d="M1 1v10l8-5z" fill="#fff" />
                  </svg>
                  {['1.2M', '864K', '412K', '96K', '2.1M', '318K'][i]}
                </div>
              )}
            </div>
          );
        })}
      </div>
    );
  };
  return (
    <div style={{...base, background: '#fff'}}>
      <div style={{position: 'absolute', top: 58, left: 16, right: 16, display: 'flex', alignItems: 'center', gap: 5}}>
        <span style={{fontWeight: 700, fontSize: 21}}>noor.studio</span>
        <Verified size={15} />
        <IcChevron size={18} />
        <div style={{flex: 1}} />
        <IcPlus size={26} />
        <IcMenu size={26} style={{marginLeft: 18}} />
      </div>
      <div style={{position: 'absolute', top: 108, left: 16, transform: `scale(${0.6 + av * 0.4})`, opacity: Math.min(1, av * 1.5)}}>
        <StoryRing size={88} art="bloom" seed={3} draw={ring} id="prof" ringScale={1.1} />
      </div>
      <div style={{position: 'absolute', top: 132, left: 128, display: 'flex'}}>
        {stat(`${Math.round(214 * count)}`, 'posts', 0)}
        {stat(countFmt(128400 * count), 'followers', 1)}
        {stat(`${Math.round(612 * count)}`, 'following', 2)}
      </div>
      <div style={{position: 'absolute', top: 206, left: 16, right: 16, fontSize: 13.5, lineHeight: 1.45}}>
        {line(0, <div style={{fontWeight: 600}}>Noor Al-Harthy</div>)}
        {line(1, <div style={{color: MUTED}}>Visual artist</div>)}
        {line(2, <div>Colour, light & quiet places. Prints available.</div>)}
        {line(3, <div style={{color: '#00376B', fontWeight: 500}}>noor.studio/portfolio</div>)}
      </div>
      {line(4, (
        <div style={{position: 'absolute', top: 302, left: 16, right: 16, display: 'flex', gap: 6}}>
          <div style={{flex: 1, height: 34, borderRadius: 8, background: '#0095F6', color: '#fff', fontWeight: 600, fontSize: 14, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>Follow</div>
          <div style={{flex: 1, height: 34, borderRadius: 8, background: '#EFEFEF', fontWeight: 600, fontSize: 14, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>Message</div>
          <div style={{width: 36, height: 34, borderRadius: 8, background: '#EFEFEF', display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
            <IcPersonAdd size={17} sw={2.1} />
          </div>
        </div>
      ))}
      <div style={{position: 'absolute', top: 352, left: 12, display: 'flex', gap: 14}}>
        {(['Travel', 'Studio', 'Prints', 'Films', 'Press'] as const).map((l, i) => {
          const p = sp(f, enterAt + 26 + i * 3, S.pop);
          const arts: ArtVariant[] = ['mountains', 'terrace', 'bauhaus', 'aurora', 'city'];
          return (
            <div key={l} style={{width: 64, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 5, transform: `scale(${p})`, opacity: Math.min(1, p)}}>
              <StoryRing size={64} art={arts[i]} seed={30 + i} seen id={`hl${i}`} />
              <div style={{fontSize: 11.5}}>{l}</div>
            </div>
          );
        })}
      </div>
      {/* tabs */}
      <div style={{position: 'absolute', top: 448, left: 0, right: 0, height: 44, display: 'flex', borderBottom: `0.5px solid ${LINE}`}}>
        {[<IcGrid key="g" size={24} color={tabP < 0.5 ? '#000' : MUTED} />, <IcReels key="r" size={24} color={tabP >= 0.5 ? '#000' : MUTED} />, <IcTag key="t" size={24} color={MUTED} />].map((ic, i) => (
          <div key={i} style={{flex: 1, display: 'flex', alignItems: 'center', justifyContent: 'center'}}>
            {ic}
          </div>
        ))}
        <div style={{position: 'absolute', bottom: -0.5, left: tabP * COL, width: COL, height: 1.5, background: '#000'}} />
      </div>
      <div style={{position: 'absolute', top: PROFILE.gridTop, left: 0, right: 0, bottom: 0, overflow: 'hidden'}}>
        <div style={{position: 'absolute', top: -PROFILE.gridTop, left: 0, width: SCREEN_W, height: SCREEN_H}}>
          {grid('grid', -tabP * 60, 1 - tabP)}
          {tabAt !== undefined && grid('reels', (1 - tabP) * 60, tabP)}
        </div>
      </div>
      <TabBar active="profile" />
    </div>
  );
};

export {IG_LINEAR};
