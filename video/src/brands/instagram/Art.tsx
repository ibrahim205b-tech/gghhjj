import React from 'react';
import {rng} from '../../engine/anim';

/*
 * Original procedural artwork used as post / story / reel content. Every image is drawn
 * in SVG at render time — no stock photography, no third-party media.
 * `t` (seconds) animates the scene so it reads as video in Reels / Stories.
 */

export type ArtVariant = 'dunes' | 'ocean' | 'mountains' | 'city' | 'bloom' | 'arches' | 'forest' | 'bauhaus' | 'aurora' | 'terrace';

let uid = 0;
export const Art: React.FC<{variant: ArtVariant; t?: number; seed?: number; style?: React.CSSProperties}> = ({variant, t = 0, seed = 1, style}) => {
  const id = React.useMemo(() => `art${uid++}`, []);
  const g = (n: string) => `${id}${n}`;
  const r = rng(seed * 997 + variant.length);
  let body: React.ReactNode;
  switch (variant) {
    case 'dunes':
      body = (
        <>
          <defs>
            <linearGradient id={g('s')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#F9E1C4" />
              <stop offset="0.6" stopColor="#F4B28A" />
              <stop offset="1" stopColor="#EE9670" />
            </linearGradient>
          </defs>
          <rect width="400" height="500" fill={`url(#${g('s')})`} />
          <circle cx={262 + t * 3} cy={178 - t * 2} r="46" fill="#FFF3DF" opacity="0.95" />
          <path d={`M0 300 C 90 ${262 + Math.sin(t) * 3} 170 268 260 300 S 380 330 400 300 V500 H0Z`} fill="#E79A6B" />
          <path d="M0 350 C 120 300 210 330 300 360 S 380 380 400 370 V500 H0Z" fill="#D27D50" />
          <path d="M0 410 C 90 380 200 380 280 420 S 360 450 400 440 V500 H0Z" fill="#B5603A" />
          <path d="M150 380 C 210 368 260 380 300 400" stroke="#F2B790" strokeWidth="2" fill="none" opacity="0.6" />
        </>
      );
      break;
    case 'ocean': {
      const lines = Array.from({length: 18}, (_, i) => i);
      body = (
        <>
          <defs>
            <linearGradient id={g('s')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#24305E" />
              <stop offset="0.55" stopColor="#E0757A" />
              <stop offset="1" stopColor="#FFC58A" />
            </linearGradient>
            <linearGradient id={g('w')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#3B3F72" />
              <stop offset="1" stopColor="#141A38" />
            </linearGradient>
          </defs>
          <rect width="400" height="290" fill={`url(#${g('s')})`} />
          <circle cx="200" cy={292 - t * 1.5} r="62" fill="#FFE1B0" />
          <rect y="290" width="400" height="210" fill={`url(#${g('w')})`} />
          {lines.map((i) => {
            const y = 296 + i * i * 0.62;
            const w = 30 + i * 9;
            const x = 200 - w / 2 + Math.sin(t * 1.6 + i) * (4 + i * 0.6);
            return <rect key={i} x={x} y={y} width={w} height={1.6 + i * 0.12} rx="1" fill="#FFD9A8" opacity={0.75 - i * 0.03} />;
          })}
        </>
      );
      break;
    }
    case 'mountains':
      body = (
        <>
          <defs>
            <linearGradient id={g('s')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#CFE0F0" />
              <stop offset="1" stopColor="#F6F0E8" />
            </linearGradient>
            <linearGradient id={g('m')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#fff" stopOpacity="0" />
              <stop offset="1" stopColor="#fff" stopOpacity="0.7" />
            </linearGradient>
          </defs>
          <rect width="400" height="500" fill={`url(#${g('s')})`} />
          <path d={`M${-20 + t * 2} 300 L90 170 L150 230 L230 120 L330 250 L420 190 V500 H-20Z`} fill="#A9BDD3" />
          <rect y="230" width="400" height="120" fill={`url(#${g('m')})`} />
          <path d="M-10 360 L70 270 L140 330 L240 230 L320 310 L410 260 V500 H-10Z" fill="#7189A6" />
          <path d="M-10 430 L60 380 L160 420 L250 350 L330 410 L410 380 V500 H-10Z" fill="#3E5573" />
          <path d="M230 120 L250 142 L238 140 L230 150 L220 138 L212 140Z" fill="#fff" opacity="0.9" />
        </>
      );
      break;
    case 'city': {
      const bld = Array.from({length: 11}, (_, i) => ({x: i * 38 - 8, w: 30 + r() * 16, h: 120 + r() * 200}));
      body = (
        <>
          <defs>
            <linearGradient id={g('s')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#2A1D52" />
              <stop offset="0.55" stopColor="#B4507A" />
              <stop offset="1" stopColor="#F4A261" />
            </linearGradient>
          </defs>
          <rect width="400" height="500" fill={`url(#${g('s')})`} />
          <circle cx="300" cy="140" r="26" fill="#FBE3C2" opacity="0.9" />
          {bld.map((b, i) => (
            <g key={i}>
              <rect x={b.x} y={500 - b.h} width={b.w} height={b.h} fill={i % 2 ? '#1D1538' : '#251B45'} />
              {Array.from({length: Math.floor(b.h / 22)}, (_, j) =>
                Array.from({length: 3}, (_, k) =>
                  r() > 0.55 ? <rect key={`${j}-${k}`} x={b.x + 5 + k * ((b.w - 10) / 3)} y={500 - b.h + 10 + j * 22} width="5" height="8" fill="#FFD27A" opacity={0.55 + 0.4 * Math.abs(Math.sin(t * 0.8 + j + k + i))} /> : null,
                ),
              )}
            </g>
          ))}
        </>
      );
      break;
    }
    case 'bloom': {
      const blobs = [
        {c: '#FF5F8F', x: 140, y: 190, r: 120},
        {c: '#FFB15C', x: 270, y: 300, r: 110},
        {c: '#8B5CF6', x: 200, y: 380, r: 130},
        {c: '#4F8BFF', x: 300, y: 140, r: 90},
      ];
      body = (
        <>
          <defs>
            <filter id={g('b')} x="-50%" y="-50%" width="200%" height="200%">
              <feGaussianBlur stdDeviation="38" />
            </filter>
          </defs>
          <rect width="400" height="500" fill="#120E26" />
          <g filter={`url(#${g('b')})`}>
            {blobs.map((b, i) => (
              <circle key={i} cx={b.x + Math.cos(t * 0.7 + i * 1.7) * 28} cy={b.y + Math.sin(t * 0.6 + i) * 24} r={b.r} fill={b.c} opacity="0.85" />
            ))}
          </g>
          <circle cx="200" cy="250" r="92" fill="none" stroke="#fff" strokeOpacity="0.5" strokeWidth="1.5" />
        </>
      );
      break;
    }
    case 'arches':
      body = (
        <>
          <rect width="400" height="500" fill="#E8C6A2" />
          {[0, 1, 2].map((i) => (
            <g key={i} transform={`translate(${30 + i * 120} 110)`}>
              <path d="M0 300 V90 A50 50 0 0 1 100 90 V300Z" fill="#9FCBEA" />
              <path d="M0 300 V90 A50 50 0 0 1 100 90 V300Z" fill="#C98C62" opacity="0.35" transform="translate(14 8)" clipPath="none" />
              <path d="M0 300 V90 A50 50 0 0 1 100 90 V300Z" fill="none" stroke="#D9AE85" strokeWidth="8" />
            </g>
          ))}
          <path d="M0 420 L400 330 V500 H0Z" fill="#C8875C" opacity="0.4" />
          <rect y="430" width="400" height="70" fill="#D7A57C" />
        </>
      );
      break;
    case 'forest':
      body = (
        <>
          <defs>
            <linearGradient id={g('s')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#E7F0DC" />
              <stop offset="1" stopColor="#BFD6B0" />
            </linearGradient>
          </defs>
          <rect width="400" height="500" fill={`url(#${g('s')})`} />
          {[
            {c: '#8DB07F', y: 300, n: 9, s: 0.8},
            {c: '#5E8A5A', y: 370, n: 8, s: 1},
            {c: '#36573A', y: 450, n: 7, s: 1.25},
          ].map((row, ri) =>
            Array.from({length: row.n}, (_, i) => {
              const x = (i / (row.n - 1)) * 420 - 10 + (ri % 2) * 20;
              const h = (90 + r() * 60) * row.s;
              return <path key={`${ri}-${i}`} d={`M${x} ${row.y - h} L${x + 26 * row.s} ${row.y} H${x - 26 * row.s}Z`} fill={row.c} />;
            }),
          )}
          <rect y="440" width="400" height="60" fill="#2E4A31" />
        </>
      );
      break;
    case 'bauhaus':
      body = (
        <>
          <rect width="400" height="500" fill="#F1E8D8" />
          <circle cx={150} cy={200} r="110" fill="#E4553D" />
          <path d="M210 330 A 100 100 0 0 1 410 330Z" fill="#1F3B73" />
          <rect x="60" y="360" width="200" height="34" fill="#F2B33D" transform={`rotate(${-8 + Math.sin(t) * 2} 160 377)`} />
          <circle cx="300" cy="150" r="26" fill="#121212" />
          <path d="M40 440 H360" stroke="#121212" strokeWidth="4" />
        </>
      );
      break;
    case 'aurora': {
      const stars = Array.from({length: 40}, () => ({x: r() * 400, y: r() * 260, s: 0.5 + r() * 1.3}));
      body = (
        <>
          <defs>
            <linearGradient id={g('s')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#040B1C" />
              <stop offset="1" stopColor="#0E2A3E" />
            </linearGradient>
            <filter id={g('b')} x="-30%" y="-30%" width="160%" height="160%">
              <feGaussianBlur stdDeviation="16" />
            </filter>
          </defs>
          <rect width="400" height="500" fill={`url(#${g('s')})`} />
          {stars.map((s, i) => (
            <circle key={i} cx={s.x} cy={s.y} r={s.s} fill="#fff" opacity={0.4 + 0.5 * Math.abs(Math.sin(t * 1.3 + i))} />
          ))}
          <g filter={`url(#${g('b')})`} opacity="0.9">
            {[
              {c: '#3DF2B0', o: 0},
              {c: '#7C5CFF', o: 1.4},
              {c: '#21C9E8', o: 2.6},
            ].map((b, i) => (
              <path
                key={i}
                d={`M-40 ${210 + i * 26} C 60 ${130 + Math.sin(t * 0.9 + b.o) * 40} 160 ${280 + Math.cos(t * 0.7 + b.o) * 40} 260 ${180 + Math.sin(t + b.o) * 30} S 420 ${150 + i * 20} 460 ${200 + i * 10}`}
                stroke={b.c}
                strokeWidth={34 - i * 6}
                fill="none"
              />
            ))}
          </g>
          <path d="M0 420 L60 380 L120 405 L190 350 L260 400 L330 370 L400 395 V500 H0Z" fill="#02060F" />
        </>
      );
      break;
    }
    case 'terrace':
      body = (
        <>
          <defs>
            <linearGradient id={g('s')} x1="0" y1="0" x2="0" y2="1">
              <stop offset="0" stopColor="#F7D9B5" />
              <stop offset="1" stopColor="#E9B98D" />
            </linearGradient>
          </defs>
          <rect width="400" height="500" fill={`url(#${g('s')})`} />
          <rect x="0" y="0" width="400" height="500" fill="#B65F3B" opacity="0.07" />
          <circle cx="200" cy="250" r="118" fill="#F6F1E9" />
          <circle cx="200" cy="250" r="96" fill="#5A3622" />
          <circle cx="200" cy="250" r="96" fill="none" stroke="#7B4B2E" strokeWidth="8" />
          <path d={`M170 236 C 190 ${216 + Math.sin(t * 2) * 4} 210 ${256 - Math.sin(t * 2) * 4} 232 236`} stroke="#D9B48F" strokeWidth="5" fill="none" strokeLinecap="round" />
          <path d="M318 220 h40 a20 20 0 0 1 0 60 h-40" stroke="#F6F1E9" strokeWidth="14" fill="none" />
          <rect x="40" y="400" width="70" height="70" rx="10" fill="#7A9E7E" />
        </>
      );
      break;
  }
  return (
    <svg viewBox="0 0 400 500" preserveAspectRatio="xMidYMid slice" style={{position: 'absolute', inset: 0, width: '100%', height: '100%', display: 'block', ...style}}>
      {body}
    </svg>
  );
};
