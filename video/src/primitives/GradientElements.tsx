import React from 'react';
import {linearGradient} from '../theme/tokens';

export const gradientTextStyle = (stops: string[], angle = 90): React.CSSProperties => ({
  backgroundImage: linearGradient(stops, angle),
  WebkitBackgroundClip: 'text',
  backgroundClip: 'text',
  color: 'transparent',
  WebkitTextFillColor: 'transparent',
});

/** Soft multi-blob glow (brand aura). `intensity` 0..1, `spin` in degrees for slow drift. */
export const GradientGlow: React.FC<{colors: string[]; size: number; x: number; y: number; intensity: number; spin?: number}> = ({colors, size, x, y, intensity, spin = 0}) => (
  <div style={{position: 'absolute', left: x - size / 2, top: y - size / 2, width: size, height: size, opacity: intensity, transform: `rotate(${spin}deg) scale(${0.7 + intensity * 0.3})`, pointerEvents: 'none'}}>
    {colors.map((c, i) => {
      const a = (i / colors.length) * Math.PI * 2;
      const r = size * 0.16;
      return (
        <div
          key={i}
          style={{
            position: 'absolute',
            left: size / 2 + Math.cos(a) * r - size * 0.3,
            top: size / 2 + Math.sin(a) * r - size * 0.3,
            width: size * 0.6,
            height: size * 0.6,
            borderRadius: '50%',
            background: c,
            filter: `blur(${size * 0.16}px)`,
            opacity: 0.55,
          }}
        />
      );
    })}
  </div>
);

/** Gradient ring (e.g. story ring). `draw` 0..1 sweeps the ring on. */
export const GradientRing: React.FC<{size: number; stroke: number; colors: string[]; draw?: number; id: string; gap?: number}> = ({size, stroke, colors, draw = 1, id, gap = 0}) => {
  const r = size / 2 - stroke / 2;
  return (
    <svg width={size} height={size} style={{position: 'absolute', left: 0, top: 0, overflow: 'visible'}}>
      <defs>
        <linearGradient id={id} x1="0" y1="1" x2="1" y2="0">
          {colors.map((c, i) => (
            <stop key={i} offset={i / (colors.length - 1)} stopColor={c} />
          ))}
        </linearGradient>
      </defs>
      <circle
        cx={size / 2}
        cy={size / 2}
        r={r - gap}
        fill="none"
        stroke={`url(#${id})`}
        strokeWidth={stroke}
        strokeLinecap="round"
        pathLength={1}
        strokeDasharray={`${draw} 1`}
        transform={`rotate(-90 ${size / 2} ${size / 2})`}
      />
    </svg>
  );
};
