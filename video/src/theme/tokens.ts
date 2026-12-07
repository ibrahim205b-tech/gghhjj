// Design tokens. Every episode can override any of these through `episode.theme`.

export const W = 1080;
export const H = 1920;

export type Theme = {
  canvas: {
    bg: string;
    grid: string; // minor grid line color
    cross: string; // crosshair marker color
    cell: number; // grid cell size (px)
    crossEvery: number; // crosshair every N cells
  };
  ink: {strong: string; body: string; muted: string; faint: string};
  accent: string; // interface colour: selections, cursor badge, pills
  accentSoft: string;
  brand: {gradient: string[]; angle: number; solid: string};
  phone: {bezel: string; frame: [string, string, string]; island: string};
  fonts: {arabic: string; latin: string; ui: string};
};

export const baseTheme: Theme = {
  canvas: {
    bg: '#FAFAFA',
    grid: 'rgba(17, 24, 39, 0.05)',
    cross: 'rgba(17, 24, 39, 0.20)',
    cell: 40,
    crossEvery: 4,
  },
  ink: {strong: '#101217', body: '#2B303B', muted: '#8B919D', faint: '#C3C8D0'},
  accent: '#0A84FF',
  accentSoft: 'rgba(10, 132, 255, 0.09)',
  brand: {gradient: ['#0A84FF', '#5E5CE6'], angle: 135, solid: '#0A84FF'},
  phone: {bezel: '#05060A', frame: ['#4A4D55', '#16171B', '#34363C'], island: '#000000'},
  fonts: {
    arabic: '"IBM Plex Sans Arabic", sans-serif',
    latin: '"Jost", sans-serif',
    ui: '"IBM Plex Sans Arabic", "Jost", sans-serif',
  },
};

export type DeepPartial<T> = {[K in keyof T]?: T[K] extends object ? DeepPartial<T[K]> : T[K]};

export const mergeTheme = (base: Theme, o: DeepPartial<Theme> = {}): Theme => {
  const out: any = {...base};
  for (const k of Object.keys(o) as (keyof Theme)[]) {
    const v: any = o[k];
    out[k] = v && typeof v === 'object' && !Array.isArray(v) ? {...(base as any)[k], ...v} : v;
  }
  return out as Theme;
};

export const linearGradient = (stops: string[], angle = 135) => `linear-gradient(${angle}deg, ${stops.join(', ')})`;

// Layered physical shadows: contact + key + ambient. `lift` (0..1) spreads them as an object rises.
export const depthShadow = (lift = 1, tint = '16, 24, 40') =>
  [
    `0 ${1 + lift}px ${2 + lift * 2}px rgba(${tint}, ${0.16 - lift * 0.04})`,
    `0 ${8 + lift * 10}px ${18 + lift * 20}px -${6}px rgba(${tint}, ${0.10 + lift * 0.06})`,
    `0 ${30 + lift * 40}px ${60 + lift * 60}px -${20 + lift * 10}px rgba(${tint}, ${0.14 + lift * 0.12})`,
  ].join(', ');
