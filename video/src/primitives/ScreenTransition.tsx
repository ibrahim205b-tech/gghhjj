import React from 'react';
import {AbsoluteFill, Sequence} from 'remotion';
import {linearTiming, TransitionSeries} from '@remotion/transitions';
import type {TransitionPresentation, TransitionPresentationComponentProps} from '@remotion/transitions';
import {E} from '../theme/easings';
import {lerp} from '../engine/anim';
import type {Rect} from '../engine/stage';
import {SCREEN_H, SCREEN_W} from '../engine/stage';
import type {ScreenItem, ScreenTransitionSpec} from '../engine/types';

/*
 * In-device screen transitions, implemented as custom TransitionSeries presentations.
 * Each is designed to mirror a real navigation gesture instead of a generic preset.
 */

type P = TransitionPresentationComponentProps<Record<string, unknown>>;
const fill: React.CSSProperties = {position: 'absolute', left: 0, top: 0, width: SCREEN_W, height: SCREEN_H, overflow: 'hidden'};
const Dim: React.FC<{a: number}> = ({a}) => (a > 0 ? <div style={{...fill, background: `rgba(0,0,0,${a})`, zIndex: 30}} /> : null);

/** App launch: splash zooms through, new screen settles from 1.05. */
const Launch: React.FC<P> = ({children, presentationDirection: d, presentationProgress: p}) =>
  d === 'exiting' ? (
    <div style={{...fill, transform: `scale(${1 + p * 0.35})`, opacity: 1 - p, filter: `blur(${p * 6}px)`}}>{children}</div>
  ) : (
    <div style={{...fill, transform: `scale(${1.05 - p * 0.05})`, opacity: p}}>{children}</div>
  );

/** Shared-element expand: entering screen grows out of a source rect with rounded corners. */
const Expand: React.FC<P> = ({children, presentationDirection: d, presentationProgress: p, passedProps}) => {
  const {rect, radius} = passedProps as {rect: Rect; radius: number};
  if (d === 'exiting')
    return (
      <div style={{...fill, transform: `scale(${1 - p * 0.06})`, borderRadius: p * 24}}>
        {children}
        <Dim a={p * 0.5} />
      </div>
    );
  const top = lerp(rect.y, 0, p);
  const left = lerp(rect.x, 0, p);
  const right = lerp(SCREEN_W - rect.x - rect.w, 0, p);
  const bottom = lerp(SCREEN_H - rect.y - rect.h, 0, p);
  const r = lerp(radius, 0, p);
  // Content starts "covering" the source rect, centred on it, and grows to full screen.
  const s0 = Math.max(rect.w / SCREEN_W, rect.h / SCREEN_H);
  const sc = lerp(s0, 1, p);
  const tx = (rect.x + rect.w / 2 - SCREEN_W / 2) * (1 - p);
  const ty = (rect.y + rect.h / 2 - SCREEN_H / 2) * (1 - p);
  return (
    <div style={{...fill, clipPath: `inset(${top}px ${right}px ${bottom}px ${left}px round ${r}px)`, zIndex: 20}}>
      <div style={{...fill, transformOrigin: '50% 50%', transform: `translate(${tx}px, ${ty}px) scale(${sc})`, opacity: Math.min(1, p * 3)}}>{children}</div>
    </div>
  );
};

/** Stories-style cube rotation (next item enters from the right). */
const Cube: React.FC<P> = ({children, presentationDirection: d, presentationProgress: p}) => {
  const persp = 900;
  if (d === 'exiting')
    return (
      <div style={{...fill, transformOrigin: '100% 50%', transform: `perspective(${persp}px) translateX(${-p * SCREEN_W}px) rotateY(${-p * 90}deg)`, backfaceVisibility: 'hidden'}}>
        {children}
        <Dim a={p * 0.55} />
      </div>
    );
  return (
    <div style={{...fill, transformOrigin: '0% 50%', transform: `perspective(${persp}px) translateX(${(1 - p) * SCREEN_W}px) rotateY(${(1 - p) * 90}deg)`, backfaceVisibility: 'hidden'}}>
      {children}
      <Dim a={(1 - p) * 0.55} />
    </div>
  );
};

/** Vertical push (Reels feed behaviour). */
const PushUp: React.FC<P> = ({children, presentationDirection: d, presentationProgress: p}) =>
  d === 'exiting' ? (
    <div style={{...fill, transform: `translateY(${-p * 28}%) scale(${1 - p * 0.04})`}}>
      {children}
      <Dim a={p * 0.6} />
    </div>
  ) : (
    <div style={{...fill, transform: `translateY(${(1 - p) * 100}%)`, boxShadow: '0 -20px 40px rgba(0,0,0,0.25)'}}>{children}</div>
  );

/** Tab switch: quick, quiet crossfade with a small lift. */
const Tab: React.FC<P> = ({children, presentationDirection: d, presentationProgress: p}) =>
  d === 'exiting' ? (
    <div style={{...fill, opacity: 1 - p}}>{children}</div>
  ) : (
    <div style={{...fill, opacity: p, transform: `translateY(${(1 - p) * 14}px)`}}>{children}</div>
  );

const make = (component: React.FC<P>, props: Record<string, unknown> = {}): TransitionPresentation<Record<string, unknown>> => ({component: component as any, props});

const presentationFor = (s: ScreenTransitionSpec) => {
  switch (s.kind) {
    case 'launch':
      return make(Launch);
    case 'expand':
      return make(Expand, {rect: s.rect, radius: s.radius ?? 12});
    case 'cube':
      return make(Cube);
    case 'pushUp':
      return make(PushUp);
    case 'tab':
      return make(Tab);
  }
};

const easeFor = (s: ScreenTransitionSpec) => (s.kind === 'tab' ? E.standard : s.kind === 'cube' ? E.inOut : E.emph);

/**
 * Builds a TransitionSeries from screens authored with ABSOLUTE start frames.
 * Screen i lasts until screen i+1's transition finishes.
 */
export const ScreenTrack: React.FC<{screens: ScreenItem[]; endFrame: number}> = ({screens, endFrame}) => {
  const origin = screens[0].start;
  const nodes: React.ReactNode[] = [];
  screens.forEach((s, i) => {
    const next = screens[i + 1];
    const end = next ? next.start + (next.transition?.frames ?? 0) : endFrame;
    if (i > 0 && s.transition) {
      nodes.push(
        <TransitionSeries.Transition
          key={`t-${s.id}`}
          presentation={presentationFor(s.transition)}
          timing={linearTiming({durationInFrames: s.transition.frames, easing: easeFor(s.transition)})}
        />,
      );
    }
    nodes.push(
      <TransitionSeries.Sequence key={s.id} durationInFrames={end - s.start}>
        <AbsoluteFill style={{width: SCREEN_W, height: SCREEN_H}}>{s.render({start: s.start})}</AbsoluteFill>
      </TransitionSeries.Sequence>,
    );
  });
  return (
    <Sequence from={origin} durationInFrames={endFrame - origin} layout="none">
      <div style={fill}>
        <TransitionSeries>{nodes}</TransitionSeries>
      </div>
    </Sequence>
  );
};
