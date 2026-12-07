import React, {createContext, useContext, useEffect, useState} from 'react';
import {continueRender, delayRender, staticFile} from 'remotion';
import manifest from '../../public/fonts/manifest.json';

type FontEntry = {family: string; weight: string; file: string; unicodeRange?: string};

let loading: Promise<void> | null = null;
const loadAll = () => {
  if (!loading) {
    loading = Promise.all(
      (manifest as FontEntry[]).map(async (f) => {
        const face = new FontFace(f.family, `url(${staticFile(f.file)}) format('woff2')`, {
          weight: f.weight,
          unicodeRange: f.unicodeRange,
          display: 'block',
        });
        await face.load();
        document.fonts.add(face);
      }),
    ).then(() => undefined);
  }
  return loading;
};

const Ctx = createContext(false);
export const useFontsReady = () => useContext(Ctx);

/** Renders children only after every local font is loaded, so text measurement is exact. */
export const FontGate: React.FC<{children: React.ReactNode}> = ({children}) => {
  const [ready, setReady] = useState(false);
  const [handle] = useState(() => delayRender('Loading fonts'));
  useEffect(() => {
    loadAll()
      .then(() => document.fonts.ready)
      .then(() => {
        setReady(true);
        continueRender(handle);
      });
  }, [handle]);
  return <Ctx.Provider value={ready}>{ready ? children : null}</Ctx.Provider>;
};

let ctx: CanvasRenderingContext2D | null = null;
/** Measure a single line of text with the real loaded font (used for shared-element layout). */
export const textWidth = (text: string, font: string) => {
  if (!ctx) ctx = document.createElement('canvas').getContext('2d');
  ctx!.font = font;
  return ctx!.measureText(text).width;
};
