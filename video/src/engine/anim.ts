import {interpolate, spring} from 'remotion';
import {E, S} from '../theme/easings';

export type Ease = (t: number) => number;

export const clamp01 = (v: number) => Math.max(0, Math.min(1, v));
export const lerp = (a: number, b: number, t: number) => a + (b - a) * t;

/** Clamped tween between two frames. */
export const tween = (f: number, f0: number, f1: number, v0 = 0, v1 = 1, ease: Ease = E.inOut) =>
  f1 <= f0 ? (f >= f1 ? v1 : v0) : interpolate(f, [f0, f1], [v0, v1], {easing: ease, extrapolateLeft: 'clamp', extrapolateRight: 'clamp'});

/** Progress 0..1 between two frames. */
export const prog = (f: number, f0: number, f1: number, ease: Ease = E.inOut) => tween(f, f0, f1, 0, 1, ease);

export type Key = {f: number; v: number; ease?: Ease};
/** Piecewise keyframes on a scalar. The ease of a key applies to the segment arriving at it. */
export const keys = (f: number, ks: Key[]) => {
  if (f <= ks[0].f) return ks[0].v;
  for (let i = 1; i < ks.length; i++) {
    if (f <= ks[i].f) return tween(f, ks[i - 1].f, ks[i].f, ks[i - 1].v, ks[i].v, ks[i].ease ?? E.inOut);
  }
  return ks[ks.length - 1].v;
};

export type ObjKey<T extends Record<string, number>> = {f: number; ease?: Ease} & T;
/** Piecewise keyframes on an object of numbers (camera, phone layout…). */
export const keysObj = <T extends Record<string, number>>(f: number, ks: ObjKey<T>[], fields: (keyof T)[]): T => {
  const out = {} as T;
  for (const k of fields) {
    out[k] = keys(
      f,
      ks.map((x) => ({f: x.f, v: x[k] as number, ease: x.ease})),
    ) as T[keyof T];
  }
  return out;
};

/** Spring progress starting at `start` (0 before). */
export const sp = (f: number, start: number, cfg: Partial<typeof S.soft> = S.soft, fps = 30, durationInFrames?: number) =>
  spring({frame: f - start, fps, config: cfg, durationInFrames});

/** In/out envelope: rises over `inDur` from `a`, falls over `outDur` before `b`. */
export const envelope = (f: number, a: number, b: number, inDur = 10, outDur = 10, ease: Ease = E.standard) =>
  Math.min(prog(f, a, a + inDur, ease), 1 - prog(f, b - outDur, b, ease));

/** Deterministic PRNG. */
export const rng = (seed: number) => () => {
  seed |= 0;
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
