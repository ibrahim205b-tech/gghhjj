import React from 'react';
import {Composition} from 'remotion';
import {AlHajjiAd} from './AlHajjiAd';
import tl from './timeline.json';

export const Root: React.FC = () => (
  <Composition
    id="AlHajjiAd"
    component={AlHajjiAd}
    durationInFrames={tl.duration * tl.fps}
    fps={tl.fps}
    width={1080}
    height={1920}
  />
);
