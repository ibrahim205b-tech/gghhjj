import {Easing} from 'remotion';

// Named curves. Use these everywhere instead of ad-hoc beziers so motion feels like one system.
export const E = {
  /** Camera & large moves: slow in, slow out. */
  inOut: Easing.bezier(0.65, 0, 0.35, 1),
  /** Camera specific: slightly front-loaded so moves feel intentional. */
  cam: Easing.bezier(0.45, 0, 0.15, 1),
  /** Entrances: fast start, long soft landing. */
  out: Easing.bezier(0.16, 1, 0.3, 1),
  /** Material-style standard. */
  standard: Easing.bezier(0.4, 0, 0.2, 1),
  /** Emphasized decelerate for UI reveals. */
  emph: Easing.bezier(0.2, 0, 0, 1),
  /** Exits. */
  in: Easing.bezier(0.55, 0, 1, 0.45),
  linear: (t: number) => t,
};

// Spring presets (Remotion spring config).
export const S = {
  gentle: {damping: 200, mass: 1, stiffness: 100},
  soft: {damping: 18, mass: 0.9, stiffness: 110},
  settle: {damping: 15, mass: 1.1, stiffness: 80},
  pop: {damping: 11, mass: 0.7, stiffness: 170},
  snappy: {damping: 22, mass: 0.6, stiffness: 220},
};
