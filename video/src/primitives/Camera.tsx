import React from 'react';
import {AbsoluteFill} from 'remotion';
import type {Ease, ObjKey} from '../engine/anim';
import {keysObj} from '../engine/anim';
import {E} from '../theme/easings';
import {camTransform, CamState, IDENTITY_CAM, PhoneGeom, PhoneState, Rect, screenToCanvas} from '../engine/stage';

type CamKey = ObjKey<Partial<CamState> & {z: number}>;

/** Resolve the camera for a frame from authored keys (missing fields default to identity). */
export const resolveCamera = (f: number, ks: CamKey[]): CamState => {
  const full = ks.map((k) => ({...IDENTITY_CAM, ...k})) as ObjKey<CamState>[];
  return keysObj<CamState>(f, full, ['fx', 'fy', 'z', 'cx', 'cy']);
};

/** Applies a camera transform to everything inside. */
export const CameraRig: React.FC<{cam: CamState; children: React.ReactNode}> = ({cam, children}) => (
  <AbsoluteFill style={{transform: camTransform(cam), transformOrigin: '0 0'}}>{children}</AbsoluteFill>
);

/**
 * CameraZoom: key that frames a screen-space rect at zoom `z`.
 * `viewY` sets where on the canvas the target is centred (keeps it clear of the header).
 */
export const cameraZoom = (f: number, rect: Rect, z: number, g: PhoneGeom, phone: PhoneState, opts: {viewY?: number; ease?: Ease} = {}): CamKey => {
  const c = screenToCanvas(rect.x + rect.w / 2, rect.y + rect.h / 2, g, phone);
  return {f, fx: c.x, fy: c.y, z, cx: 540, cy: opts.viewY ?? 1000, ease: opts.ease ?? E.cam};
};

/** CameraPan: keep zoom, travel to a new screen point. */
export const cameraPan = (f: number, sx: number, sy: number, z: number, g: PhoneGeom, phone: PhoneState, opts: {viewY?: number; ease?: Ease} = {}): CamKey => {
  const c = screenToCanvas(sx, sy, g, phone);
  return {f, fx: c.x, fy: c.y, z, cx: 540, cy: opts.viewY ?? 1000, ease: opts.ease ?? E.inOut};
};

/** Return to the neutral framing. */
export const cameraReset = (f: number, ease: Ease = E.cam): CamKey => ({f, ...IDENTITY_CAM, ease});
