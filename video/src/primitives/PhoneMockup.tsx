import React from 'react';
import {phoneGeom, SCREEN_H, SCREEN_W} from '../engine/stage';
import {useTheme} from './ThemeContext';

/** Status bar drawn in logical screen points (393 wide). */
export const StatusBar: React.FC<{tone: 'dark' | 'light'}> = ({tone}) => {
  const c = tone === 'dark' ? '#000' : '#fff';
  return (
    <div style={{position: 'absolute', top: 0, left: 0, width: SCREEN_W, height: 54, pointerEvents: 'none', zIndex: 50}}>
      <div style={{position: 'absolute', left: 52, top: 17, fontFamily: '"Jost", sans-serif', fontWeight: 600, fontSize: 17, color: c, letterSpacing: 0.2}}>9:41</div>
      <svg width={80} height={14} viewBox="0 0 80 14" style={{position: 'absolute', right: 26, top: 21}}>
        {[0, 1, 2, 3].map((i) => (
          <rect key={i} x={i * 5} y={10 - i * 2.6 - 2} width={3.2} height={i * 2.6 + 2.4} rx={0.8} fill={c} />
        ))}
        <path d="M33 4.6a8.6 8.6 0 0 1 11.6 0l-1.3 1.4a6.7 6.7 0 0 0-9 0zM35.6 7.4a4.8 4.8 0 0 1 6.4 0l-1.3 1.4a2.9 2.9 0 0 0-3.8 0zM38.8 10.2l1.3 1.4-1.3 1.3-1.3-1.3z" fill={c} />
        <rect x={52} y={1.5} width={23} height={11} rx={3.4} fill="none" stroke={c} strokeOpacity={0.4} strokeWidth={1} />
        <rect x={54} y={3.5} width={17} height={7} rx={1.8} fill={c} />
        <path d="M76.5 5.2v3.6a1.9 1.9 0 0 0 0-3.6z" fill={c} fillOpacity={0.45} />
      </svg>
    </div>
  );
};

type Props = {
  width: number;
  statusTone?: 'dark' | 'light';
  screenBg?: string;
  /** Screen content, authored at 393×852 logical points. */
  children: React.ReactNode;
  /** Overlays clipped to the screen (spotlight dims). */
  screenOverlay?: React.ReactNode;
  /** Overlays not clipped (selection boxes with handles), same coordinate space. */
  overlay?: React.ReactNode;
  /** 0..1 – how high the device floats (spreads the shadow). */
  lift?: number;
};

/**
 * Premium phone: titanium edge, thin black bezel, Dynamic Island, side buttons,
 * subtle glass sheen and layered physical shadows.
 */
export const PhoneMockup: React.FC<Props> = ({width, statusTone = 'dark', screenBg = '#fff', children, screenOverlay, overlay, lift = 1}) => {
  const t = useTheme();
  const g = phoneGeom(width);
  const edge = Math.max(2, width * 0.006);
  const innerR = g.radius - g.bezel;
  const btn = (side: 'l' | 'r', top: number, h: number) => (
    <div
      style={{
        position: 'absolute',
        [side === 'l' ? 'left' : 'right']: -edge * 0.9,
        top: g.height * top,
        width: edge * 1.6,
        height: g.height * h,
        borderRadius: edge,
        background: `linear-gradient(90deg, ${t.phone.frame[1]}, ${t.phone.frame[0]}, ${t.phone.frame[1]})`,
      }}
    />
  );
  const screenLayer: React.CSSProperties = {
    position: 'absolute',
    left: g.bezel,
    top: g.bezel,
    width: SCREEN_W,
    height: SCREEN_H,
    transform: `scale(${g.k})`,
    transformOrigin: '0 0',
  };
  return (
    <div style={{position: 'relative', width: g.width, height: g.height}}>
      {/* floor shadow */}
      <div
        style={{
          position: 'absolute',
          left: '12%',
          right: '12%',
          bottom: -30 - lift * 30,
          height: 60,
          borderRadius: '50%',
          background: 'radial-gradient(closest-side, rgba(16,24,40,0.28), rgba(16,24,40,0))',
          filter: `blur(${10 + lift * 10}px)`,
          opacity: 0.55 + lift * 0.25,
        }}
      />
      {btn('l', 0.17, 0.035)}
      {btn('l', 0.235, 0.065)}
      {btn('l', 0.315, 0.065)}
      {btn('r', 0.26, 0.1)}
      {/* titanium edge + shadows */}
      <div
        style={{
          position: 'absolute',
          inset: 0,
          borderRadius: g.radius,
          background: `linear-gradient(145deg, ${t.phone.frame[0]}, ${t.phone.frame[1]} 38%, ${t.phone.frame[2]} 70%, ${t.phone.frame[1]})`,
          boxShadow: [
            `0 ${1 + lift}px ${3 + lift * 2}px rgba(10,14,25,0.28)`,
            `0 ${14 + lift * 14}px ${30 + lift * 24}px -10px rgba(16,24,40,${0.16 + lift * 0.06})`,
            `0 ${50 + lift * 40}px ${90 + lift * 60}px -30px rgba(16,24,40,${0.22 + lift * 0.1})`,
          ].join(', '),
        }}
      />
      {/* black bezel */}
      <div style={{position: 'absolute', inset: edge, borderRadius: g.radius - edge, background: t.phone.bezel, boxShadow: 'inset 0 0 0 1px rgba(255,255,255,0.06)'}} />
      {/* screen */}
      <div style={{position: 'absolute', left: g.bezel, top: g.bezel, width: g.width - 2 * g.bezel, height: g.height - 2 * g.bezel, borderRadius: innerR, overflow: 'hidden', background: screenBg, isolation: 'isolate'}}>
        <div style={{...screenLayer, left: 0, top: 0}}>
          {children}
          {screenOverlay}
          <StatusBar tone={statusTone} />
          {/* Dynamic Island */}
          <div style={{position: 'absolute', top: 11, left: (SCREEN_W - 124) / 2, width: 124, height: 36, borderRadius: 18, background: t.phone.island, zIndex: 60}}>
            <div style={{position: 'absolute', right: 14, top: 12, width: 12, height: 12, borderRadius: 6, background: 'radial-gradient(circle at 40% 40%, #2a3350, #0a0c14 70%)'}} />
          </div>
          {/* home indicator */}
          <div style={{position: 'absolute', bottom: 8, left: (SCREEN_W - 134) / 2, width: 134, height: 5, borderRadius: 3, background: statusTone === 'dark' ? '#000' : '#fff', opacity: 0.9, zIndex: 60}} />
        </div>
        {/* glass sheen */}
        <div style={{position: 'absolute', inset: 0, background: 'linear-gradient(115deg, rgba(255,255,255,0.10) 0%, rgba(255,255,255,0) 32%, rgba(255,255,255,0) 70%, rgba(255,255,255,0.04) 100%)', pointerEvents: 'none', zIndex: 70}} />
      </div>
      {overlay ? <div style={screenLayer}>{overlay}</div> : null}
    </div>
  );
};
