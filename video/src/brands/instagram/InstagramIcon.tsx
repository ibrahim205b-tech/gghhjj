import React from 'react';

export const IG_GRADIENT = ['#FEDA75', '#FA7E1E', '#D62976', '#962FBF', '#4F5BD5'];
export const IG_LINEAR = 'linear-gradient(45deg, #FEDA75 0%, #FA7E1E 25%, #D62976 52%, #962FBF 76%, #4F5BD5 100%)';

let uid = 0;
/**
 * App icon: rounded-square with the brand's radial gradient and a white camera glyph.
 * `draw` (0..1) strokes the glyph on, used for the opening reveal.
 */
export const InstagramIcon: React.FC<{size: number; draw?: number; shadow?: boolean}> = ({size, draw = 1, shadow = true}) => {
  const id = React.useMemo(() => `igi${uid++}`, []);
  const sw = 7.2;
  return (
    <div
      style={{
        width: size,
        height: size,
        borderRadius: size * 0.235,
        overflow: 'hidden',
        position: 'relative',
        boxShadow: shadow ? `0 ${size * 0.06}px ${size * 0.16}px -${size * 0.04}px rgba(150,47,191,0.45), 0 ${size * 0.01}px ${size * 0.03}px rgba(16,24,40,0.18)` : undefined,
      }}
    >
      <svg width={size} height={size} viewBox="0 0 100 100" style={{position: 'absolute', inset: 0}}>
        <defs>
          <radialGradient id={`${id}r`} cx="0.28" cy="1.08" r="1.25">
            <stop offset="0" stopColor="#FED576" />
            <stop offset="0.22" stopColor="#F47133" />
            <stop offset="0.48" stopColor="#D62976" />
            <stop offset="0.78" stopColor="#962FBF" />
            <stop offset="1" stopColor="#4F5BD5" />
          </radialGradient>
          <linearGradient id={`${id}s`} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0" stopColor="#fff" stopOpacity={0.16} />
            <stop offset="0.5" stopColor="#fff" stopOpacity={0} />
          </linearGradient>
        </defs>
        <rect width="100" height="100" fill={`url(#${id}r)`} />
        <rect width="100" height="100" fill={`url(#${id}s)`} />
        <g fill="none" stroke="#fff" strokeWidth={sw} strokeLinecap="round">
          <rect x="22" y="22" width="56" height="56" rx="16" pathLength={1} strokeDasharray={`${draw} 1`} />
          <circle cx="50" cy="50" r="13.5" pathLength={1} strokeDasharray={`${Math.max(0, draw * 1.25 - 0.25)} 1`} transform="rotate(-90 50 50)" />
        </g>
        <circle cx="66.5" cy="33.5" r={4.3 * Math.max(0, Math.min(1, draw * 3 - 2))} fill="#fff" />
      </svg>
    </div>
  );
};
