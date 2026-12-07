import React from 'react';
import {Art, ArtVariant} from './Art';
import {IG_GRADIENT} from './InstagramIcon';
import {GradientRing} from '../../primitives/GradientElements';
import {IcBookmark, IcComment, IcHeart, IcHome, IcMore, IcPlus, IcReels, IcSearch, IcSend, Verified} from './icons';
import {E, S} from '../../theme/easings';
import {prog, sp} from '../../engine/anim';

export const UI_FONT = '"IBM Plex Sans Arabic", "Jost", sans-serif';
export const LINE = '#DBDBDB';
export const MUTED = '#737373';

/** Fictional accounts — all names and content are invented for this concept. */
export const ACCOUNTS = [
  {user: 'noor.studio', art: 'bloom' as ArtVariant, seed: 3},
  {user: 'layla.frames', art: 'dunes' as ArtVariant, seed: 5},
  {user: 'omar.builds', art: 'bauhaus' as ArtVariant, seed: 2},
  {user: 'sara.travels', art: 'mountains' as ArtVariant, seed: 7},
  {user: 'yusuf.design', art: 'arches' as ArtVariant, seed: 9},
  {user: 'maya.lens', art: 'aurora' as ArtVariant, seed: 4},
  {user: 'karim.film', art: 'city' as ArtVariant, seed: 6},
];

/** StoryRing: gradient ring + white gap + avatar. `seen` uses a grey hairline ring. */
export const StoryRing: React.FC<{size: number; art: ArtVariant; seed?: number; seen?: boolean; draw?: number; id: string; ringScale?: number}> = ({size, art, seed = 1, seen, draw = 1, id, ringScale = 1}) => {
  const ring = Math.max(2, size * 0.04) * ringScale;
  const gap = size * 0.05;
  return (
    <div style={{position: 'relative', width: size, height: size}}>
      {seen ? (
        <div style={{position: 'absolute', inset: 0, borderRadius: '50%', border: `${Math.max(1, ring * 0.45)}px solid ${LINE}`}} />
      ) : (
        <GradientRing size={size} stroke={ring} colors={IG_GRADIENT} draw={draw} id={id} />
      )}
      <div style={{position: 'absolute', inset: ring + gap, borderRadius: '50%', overflow: 'hidden', background: '#eee'}}>
        <Art variant={art} seed={seed} />
      </div>
    </div>
  );
};

export const Avatar: React.FC<{size: number; art: ArtVariant; seed?: number}> = ({size, art, seed}) => (
  <div style={{position: 'relative', width: size, height: size, borderRadius: '50%', overflow: 'hidden', flex: 'none'}}>
    <Art variant={art} seed={seed} />
  </div>
);

export type Tab = 'home' | 'search' | 'reels' | 'profile';
export const TabBar: React.FC<{active: Tab; dark?: boolean}> = ({active, dark}) => {
  const c = dark ? '#fff' : '#000';
  const bg = dark ? '#000' : '#fff';
  return (
    <div style={{position: 'absolute', left: 0, right: 0, bottom: 0, height: 83, background: bg, borderTop: `0.5px solid ${dark ? '#262626' : LINE}`, zIndex: 20}}>
      <div style={{display: 'flex', justifyContent: 'space-around', alignItems: 'center', height: 49, padding: '0 6px'}}>
        <IcHome size={26} color={c} fill={bg} active={active === 'home'} />
        <IcSearch size={26} color={c} active={active === 'search'} />
        <IcPlus size={26} color={c} />
        <IcReels size={26} color={c} fill={bg} active={active === 'reels'} />
        <div style={{width: 28, height: 28, borderRadius: 14, padding: 1.5, border: active === 'profile' ? `2px solid ${c}` : '2px solid transparent'}}>
          <Avatar size={active === 'profile' ? 21 : 24} art="bloom" seed={3} />
        </div>
      </div>
    </div>
  );
};

/** Big heart that pops over media on double-tap. */
export const LikeBurst: React.FC<{frame: number; at: number; size?: number}> = ({frame, at, size = 96}) => {
  if (frame < at || frame > at + 34) return null;
  const s = sp(frame, at, S.pop);
  const out = prog(frame, at + 20, at + 34, E.in);
  return (
    <div style={{position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center', pointerEvents: 'none', zIndex: 10}}>
      <div style={{transform: `scale(${s * (1 - out * 0.25)}) translateY(${-out * 30}px)`, opacity: 1 - out, filter: 'drop-shadow(0 6px 16px rgba(0,0,0,0.3))'}}>
        <svg width={size} height={size} viewBox="0 0 24 24">
          <path d="M12 20.3s-7.8-4.6-8.9-10A4.9 4.9 0 0 1 12 6.9a4.9 4.9 0 0 1 8.9 3.4c-1.1 5.4-8.9 10-8.9 10z" fill="#fff" />
        </svg>
      </div>
    </div>
  );
};

/** Heart icon that fills + bounces when liked, with a small particle ring. */
export const LikeHeart: React.FC<{frame: number; at?: number; size?: number; color?: string}> = ({frame, at, size = 26, color = '#000'}) => {
  const liked = at !== undefined && frame >= at;
  const s = at === undefined ? 1 : frame < at ? 1 : 1 + (sp(frame, at, S.pop) - 1) * 0.6 + Math.max(0, 0.35 * (1 - prog(frame, at, at + 10, E.out)));
  const burst = at === undefined ? 1 : prog(frame, at, at + 16, E.out);
  return (
    <div style={{position: 'relative', width: size, height: size}}>
      {liked && burst < 1 && (
        <svg width={size * 2.4} height={size * 2.4} viewBox="-30 -30 60 60" style={{position: 'absolute', left: -size * 0.7, top: -size * 0.7}}>
          {Array.from({length: 8}, (_, i) => {
            const a = (i / 8) * Math.PI * 2;
            const d = 12 + burst * 14;
            return <circle key={i} cx={Math.cos(a) * d} cy={Math.sin(a) * d} r={2.2 * (1 - burst)} fill={i % 2 ? '#FF3040' : '#FA7E1E'} />;
          })}
        </svg>
      )}
      <div style={{transform: `scale(${s})`}}>
        <IcHeart size={size} color={color} filled={liked} />
      </div>
    </div>
  );
};

export type PostData = {user: string; avatar: ArtVariant; avatarSeed: number; location?: string; art: ArtVariant; artSeed: number; likes: number; caption: string; comments: number; time: string; verified?: boolean};

export const fmt = (n: number) => n.toLocaleString('en-US');

/** Feed post card (393 wide). `likeAt` = local frame of a double-tap like. */
export const Post: React.FC<{p: PostData; frame: number; likeAt?: number; artT?: number}> = ({p, frame, likeAt, artT = 0}) => {
  const liked = likeAt !== undefined && frame >= likeAt;
  return (
    <div style={{width: 393, fontFamily: UI_FONT, color: '#000'}}>
      <div style={{height: 54, display: 'flex', alignItems: 'center', padding: '0 12px', gap: 10}}>
        <div style={{width: 34, height: 34}}>
          <StoryRing size={34} art={p.avatar} seed={p.avatarSeed} id={`pr-${p.user}`} />
        </div>
        <div style={{flex: 1, lineHeight: 1.2}}>
          <div style={{fontWeight: 600, fontSize: 13.5, display: 'flex', alignItems: 'center', gap: 4}}>
            {p.user}
            {p.verified && <Verified size={12} />}
          </div>
          {p.location && <div style={{fontSize: 11.5, color: '#262626'}}>{p.location}</div>}
        </div>
        <IcMore size={20} />
      </div>
      <div style={{position: 'relative', width: 393, height: 491, overflow: 'hidden', background: '#eee'}}>
        <Art variant={p.art} seed={p.artSeed} t={artT} />
        {likeAt !== undefined && <LikeBurst frame={frame} at={likeAt} />}
      </div>
      <div style={{height: 46, display: 'flex', alignItems: 'center', padding: '0 14px', gap: 16}}>
        <LikeHeart frame={frame} at={likeAt} />
        <IcComment size={25} />
        <IcSend size={24} />
        <div style={{flex: 1}} />
        <IcBookmark size={25} />
      </div>
      <div style={{padding: '0 14px', fontSize: 13.5, lineHeight: 1.45}}>
        <div style={{fontWeight: 600}}>{fmt(p.likes + (liked ? 1 : 0))} likes</div>
        <div>
          <span style={{fontWeight: 600}}>{p.user}</span> {p.caption}
        </div>
        <div style={{color: MUTED, marginTop: 2}}>View all {p.comments} comments</div>
        <div style={{color: MUTED, fontSize: 11, marginTop: 2}}>{p.time}</div>
      </div>
    </div>
  );
};
