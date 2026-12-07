import type React from 'react';
import type {Ease, Key, ObjKey} from './anim';
import type {CamState, PhoneState, Rect} from './stage';
import type {DeepPartial, Theme} from '../theme/tokens';

/** One word of Arabic/Latin display text. `hl` highlights a keyword. */
export type Word = {t: string; hl?: 'accent' | 'brand'};

export type ScreenTransitionSpec =
  | {kind: 'launch'; frames: number}
  | {kind: 'expand'; frames: number; rect: Rect; radius?: number}
  | {kind: 'cube'; frames: number}
  | {kind: 'pushUp'; frames: number}
  | {kind: 'tab'; frames: number};

export type ScreenItem = {
  id: string;
  /** Absolute frame where this screen's incoming transition begins. */
  start: number;
  transition?: ScreenTransitionSpec;
  statusTone?: 'dark' | 'light';
  /** `start` = absolute frame the screen's sequence begins (use it to convert local→absolute frames). */
  render: (p: {start: number}) => React.ReactNode;
};

export type Overlay =
  | {kind: 'selection'; from: number; to: number; rect: Rect; label?: string}
  | {kind: 'spotlight'; from: number; to: number; rect: Rect; radius?: number};

export type CursorKey = {
  f: number;
  x: number;
  y: number;
  /** 'screen' = logical phone points (default), 'canvas' = absolute canvas pixels. */
  space?: 'screen' | 'canvas';
  /** Arc strength for the segment arriving at this key (0 = straight, used for drags). */
  arc?: number;
  ease?: Ease;
};

export type CursorTrack = {
  keys: CursorKey[];
  clicks: number[];
  holds: [number, number][];
  visible: Key[];
};

export type Section = {from: number; to: number; eyebrow: string; title: Word[]};

export type Callout = {
  from: number;
  to: number;
  /** Anchor on the phone screen (logical points). */
  anchor: {x: number; y: number};
  /** Card top-left on canvas. */
  card: {x: number; y: number};
  icon: React.ReactNode;
  value: string;
  label: string;
};

export type Caption = {text: string; startMs: number; endMs: number; highlight?: boolean};

export type EpisodeConfig = {
  id: string;
  fps: number;
  durationInFrames: number;
  theme?: DeepPartial<Theme>;
  brand: {
    lockupText: string;
    topLeft: string;
    topRight: string;
    disclaimer: string;
    /** Brand icon renderer; `draw` 0..1 animates the glyph stroke. */
    icon: (p: {size: number; draw: number}) => React.ReactNode;
  };
  /** Shared-element flight of the brand icon from the hook into the header lockup. */
  iconFlight: {hookCenter: {x: number; y: number}; hookSize: number; from: number; to: number; appear: number};
  lockup: {from: number; to: number};
  hook: {from: number; to: number; render: () => React.ReactNode};
  phone: {width: number; keys: ObjKey<PhoneState>[]};
  camera: ObjKey<Partial<CamState> & {z: number}>[];
  screens: ScreenItem[];
  overlays: Overlay[];
  cursor: CursorTrack;
  sections: Section[];
  pill: {visible: Key[]; label: (frame: number) => {ar: string; en: string}};
  callouts: Callout[];
  finale: {from: number; render: (ctx: StageCtx) => React.ReactNode};
  audio: {voiceover?: string; music?: string; musicVolume?: number};
  captions: Caption[];
};

/** Live stage state handed to brand layers that need to anchor to the phone. */
export type StageCtx = {
  frame: number;
  theme: Theme;
  phone: PhoneState;
  cam: CamState;
  project: (sx: number, sy: number) => {x: number; y: number};
};
