import React from 'react';
import {E} from '../theme/easings';
import {prog, tween} from '../engine/anim';
import type {Caption, Word} from '../engine/types';
import {useTheme} from './ThemeContext';
import {gradientTextStyle} from './GradientElements';

/*
 * Arabic rule: animate WHOLE WORDS only. Each word is an unbroken inline-block, so letter
 * joining (contextual shaping) is never interrupted. Never split Arabic into letters.
 */

const wordColor = (w: Word, t: ReturnType<typeof useTheme>, base: string): React.CSSProperties =>
  w.hl === 'brand' ? gradientTextStyle(t.brand.gradient, t.brand.angle) : {color: w.hl === 'accent' ? t.accent : base};

/** Word-by-word reveal (rise + unblur). Works for RTL Arabic and LTR Latin. */
export const WordReveal: React.FC<{
  words: Word[];
  frame: number;
  start: number;
  stagger?: number;
  dur?: number;
  exitAt?: number;
  dir?: 'rtl' | 'ltr';
  style?: React.CSSProperties;
  color?: string;
}> = ({words, frame, start, stagger = 4, dur = 16, exitAt, dir = 'rtl', style, color}) => {
  const t = useTheme();
  const base = color ?? t.ink.strong;
  const exit = exitAt === undefined ? 0 : prog(frame, exitAt, exitAt + 10, E.in);
  return (
    <div style={{display: 'flex', direction: dir, justifyContent: 'center', gap: '0.26em', flexWrap: 'wrap', ...style}}>
      {words.map((w, i) => {
        const p = prog(frame, start + i * stagger, start + i * stagger + dur, E.out);
        return (
          <span
            key={i}
            style={{
              display: 'inline-block',
              opacity: p * (1 - exit),
              transform: `translateY(${(1 - p) * 0.38 + exit * -0.25}em)`,
              filter: `blur(${(1 - p) * 6 + exit * 4}px)`,
              ...wordColor(w, t, base),
            }}
          >
            {w.t}
          </span>
        );
      })}
    </div>
  );
};

/** Latin-only per-letter rise (never use for Arabic). */
export const LetterRise: React.FC<{text: string; frame: number; start: number; stagger?: number; style?: React.CSSProperties; letterStyle?: React.CSSProperties}> = ({
  text,
  frame,
  start,
  stagger = 1.6,
  style,
  letterStyle,
}) => (
  <div style={{display: 'flex', justifyContent: 'center', overflow: 'visible', ...style}}>
    {[...text].map((ch, i) => {
      const p = prog(frame, start + i * stagger, start + i * stagger + 18, E.out);
      return (
        <span key={i} style={{display: 'inline-block', whiteSpace: 'pre', opacity: p, transform: `translateY(${(1 - p) * 0.55}em)`, filter: `blur(${(1 - p) * 5}px)`, ...letterStyle}}>
          {ch}
        </span>
      );
    })}
  </div>
);

/** Typing effect for Latin text; Arabic types word by word to keep joining intact. */
export const TypeOn: React.FC<{text: string; frame: number; start: number; cps?: number; caret?: boolean; style?: React.CSSProperties; caretColor?: string}> = ({
  text,
  frame,
  start,
  cps = 14,
  caret = true,
  style,
  caretColor,
}) => {
  const isArabic = /[؀-ۿ]/.test(text);
  const elapsed = Math.max(0, frame - start) / 30;
  let shown: string;
  if (isArabic) {
    const ws = text.split(' ');
    shown = ws.slice(0, Math.min(ws.length, Math.floor(elapsed * (cps / 5)))).join(' ');
  } else shown = text.slice(0, Math.min(text.length, Math.floor(elapsed * cps)));
  const blink = Math.floor(frame / 15) % 2 === 0 || shown.length < text.length;
  return (
    <span style={{whiteSpace: 'pre', ...style}}>
      {shown}
      {caret && <span style={{display: 'inline-block', width: 2, height: '1.05em', marginLeft: 1, verticalAlign: '-0.15em', background: caretColor ?? 'currentColor', opacity: blink ? 1 : 0}} />}
    </span>
  );
};

/**
 * Karaoke captions driven by real voiceover timestamps (ms). Words are paged into
 * short lines; spoken words go from faint to strong, highlighted keywords use the accent.
 */
export const KaraokeCaption: React.FC<{captions: Caption[]; frame: number; fps: number; maxWords?: number; style?: React.CSSProperties}> = ({captions, frame, fps, maxWords = 5, style}) => {
  const t = useTheme();
  if (!captions.length) return null;
  const ms = (frame / fps) * 1000;
  // Build pages: break on max words or a pause > 450ms.
  const pages: Caption[][] = [];
  let cur: Caption[] = [];
  captions.forEach((c, i) => {
    const gap = i > 0 ? c.startMs - captions[i - 1].endMs : 0;
    if (cur.length >= maxWords || gap > 450) {
      pages.push(cur);
      cur = [];
    }
    cur.push(c);
  });
  if (cur.length) pages.push(cur);
  const page = pages.find((p) => ms >= p[0].startMs - 120 && ms <= p[p.length - 1].endMs + 250);
  if (!page) return null;
  const pin = tween(ms, page[0].startMs - 120, page[0].startMs + 80, 0, 1, E.out);
  const pout = 1 - tween(ms, page[page.length - 1].endMs + 100, page[page.length - 1].endMs + 250, 0, 1, E.in);
  return (
    <div style={{display: 'flex', direction: 'rtl', justifyContent: 'center', gap: '0.28em', opacity: Math.min(pin, pout), transform: `translateY(${(1 - pin) * 10}px)`, ...style}}>
      {page.map((c, i) => {
        const spoken = tween(ms, c.startMs - 40, c.startMs + 120, 0, 1, E.standard);
        const color = c.highlight && spoken > 0.5 ? t.accent : spoken > 0.5 ? t.ink.strong : t.ink.faint;
        return (
          <span key={i} style={{display: 'inline-block', color, transition: 'none', transform: `scale(${1 + (c.highlight ? spoken * 0.04 : 0)})`}}>
            {c.text}
          </span>
        );
      })}
    </div>
  );
};
