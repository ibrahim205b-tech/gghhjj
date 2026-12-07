// Stage geometry: maps screen-space UI coordinates (logical phone points) through the
// phone's 3D transform and the camera to final canvas pixels. Cursor, callouts and
// selections all use this, so they stay locked to UI elements during any camera move.

export const SCREEN_W = 393; // logical points (modern 6.1" phone)
export const SCREEN_H = 852;
export const PERSPECTIVE = 2600;

export type Rect = {x: number; y: number; w: number; h: number};
export type Pt = {x: number; y: number};

export type PhoneGeom = {width: number; height: number; bezel: number; k: number; radius: number};
export const phoneGeom = (width: number): PhoneGeom => {
  const bezel = Math.round(width * 0.026);
  const k = (width - 2 * bezel) / SCREEN_W;
  return {width, bezel, k, height: SCREEN_H * k + 2 * bezel, radius: width * 0.158};
};

/** Phone placement on the canvas: centre, uniform scale, tilt (degrees). */
export type PhoneState = {cx: number; cy: number; s: number; rx: number; ry: number};
/** Camera: canvas point (fx,fy) is shown at viewport point (cx,cy) with zoom z. */
export type CamState = {fx: number; fy: number; z: number; cx: number; cy: number};

export const IDENTITY_CAM: CamState = {fx: 540, fy: 960, z: 1, cx: 540, cy: 960};

export const phoneTransform = (p: PhoneState) =>
  `perspective(${PERSPECTIVE}px) rotateY(${p.ry}deg) rotateX(${p.rx}deg) scale(${p.s})`;

export const camTransform = (c: CamState) => `translate(${c.cx - c.fx * c.z}px, ${c.cy - c.fy * c.z}px) scale(${c.z})`;

const rad = (d: number) => (d * Math.PI) / 180;

/** Point relative to phone centre (unscaled px) → canvas, matching phoneTransform exactly. */
export const projectLocal = (lx: number, ly: number, p: PhoneState): Pt => {
  const x = lx * p.s;
  const y = ly * p.s;
  const ax = rad(p.rx);
  const ay = rad(p.ry);
  const y1 = y * Math.cos(ax);
  const z1 = y * Math.sin(ax);
  const x2 = x * Math.cos(ay) + z1 * Math.sin(ay);
  const z2 = -x * Math.sin(ay) + z1 * Math.cos(ay);
  const persp = PERSPECTIVE / (PERSPECTIVE - z2);
  return {x: p.cx + x2 * persp, y: p.cy + y1 * persp};
};

export const applyCam = (pt: Pt, c: CamState): Pt => ({x: c.cx + (pt.x - c.fx) * c.z, y: c.cy + (pt.y - c.fy) * c.z});

export const screenToLocal = (sx: number, sy: number, g: PhoneGeom): Pt => ({
  x: -g.width / 2 + g.bezel + sx * g.k,
  y: -g.height / 2 + g.bezel + sy * g.k,
});

/** Screen point → final canvas pixel. */
export const projectScreen = (sx: number, sy: number, g: PhoneGeom, p: PhoneState, c: CamState): Pt => {
  const l = screenToLocal(sx, sy, g);
  return applyCam(projectLocal(l.x, l.y, p), c);
};

/** Screen point → canvas pixel before camera (for authoring camera focus targets). */
export const screenToCanvas = (sx: number, sy: number, g: PhoneGeom, p: PhoneState): Pt => {
  const l = screenToLocal(sx, sy, g);
  return projectLocal(l.x, l.y, p);
};
