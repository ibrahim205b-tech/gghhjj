import React from 'react';
import {AbsoluteFill} from 'remotion';
import {useTheme} from './ThemeContext';
import {H, W} from '../theme/tokens';

/**
 * Figma-style canvas: soft off-white, hairline square grid, crosshair marks at major
 * intersections. `reveal` (0..1) grows the grid out from the centre with a soft edge.
 * `shift` lets the grid parallax slightly with the camera for depth.
 */
export const GridBackground: React.FC<{reveal?: number; shift?: {x: number; y: number}}> = ({reveal = 1, shift = {x: 0, y: 0}}) => {
  const t = useTheme();
  const {cell, crossEvery} = t.canvas;
  const major = cell * crossEvery;
  const arm = 7;
  const r = 200 + reveal * 1500;
  return (
    <AbsoluteFill style={{background: t.canvas.bg}}>
      <svg width={W} height={H} style={{position: 'absolute', inset: 0}}>
        <defs>
          <pattern id="minor" width={cell} height={cell} patternUnits="userSpaceOnUse" x={(W / 2 + shift.x) % cell} y={(H / 2 + shift.y) % cell}>
            <path d={`M ${cell} 0 L 0 0 0 ${cell}`} fill="none" stroke={t.canvas.grid} strokeWidth={1} />
          </pattern>
          <pattern id="cross" width={major} height={major} patternUnits="userSpaceOnUse" x={(W / 2 + shift.x) % major} y={(H / 2 + shift.y) % major}>
            <path d={`M ${-arm} 0 H ${arm} M 0 ${-arm} V ${arm}`} stroke={t.canvas.cross} strokeWidth={1.4} transform={`translate(${major / 2} ${major / 2})`} />
          </pattern>
          <radialGradient id="reveal" cx="50%" cy="50%" r="50%">
            <stop offset="0.82" stopColor="#fff" />
            <stop offset="1" stopColor="#000" />
          </radialGradient>
          <mask id="revealMask">
            <circle cx={W / 2} cy={H / 2} r={r} fill="url(#reveal)" />
          </mask>
          <radialGradient id="vignette" cx="50%" cy="45%" r="75%">
            <stop offset="0.6" stopColor={t.canvas.bg} stopOpacity={0} />
            <stop offset="1" stopColor="#E9EBEF" stopOpacity={0.55} />
          </radialGradient>
        </defs>
        <g mask="url(#revealMask)">
          <rect width={W} height={H} fill="url(#minor)" />
          <rect width={W} height={H} fill="url(#cross)" />
        </g>
        <rect width={W} height={H} fill="url(#vignette)" />
      </svg>
    </AbsoluteFill>
  );
};
