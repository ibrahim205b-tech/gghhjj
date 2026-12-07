import React from 'react';
import {AbsoluteFill, Composition, useCurrentFrame} from 'remotion';
import {Episode} from './engine/Episode';
import {instagramEp01} from './episodes/instagram-ep01/episode';
import {H, W, baseTheme} from './theme/tokens';
import {FontGate} from './theme/fonts';
import {ThemeProvider} from './primitives/ThemeContext';
import {GridBackground} from './primitives/GridBackground';
import {KaraokeCaption} from './primitives/AnimatedTypography';
import type {Caption} from './engine/types';

/** QC-only: exercises the karaoke caption engine with synthetic timings on a known line. */
const sample: Caption[] = ['تجربة', 'مختلفة', 'لتطبيق', 'إنستغرام'].map((text, i) => ({text, startMs: 300 + i * 420, endMs: 300 + i * 420 + 380, highlight: i === 3}));
const CaptionTest: React.FC = () => {
  const f = useCurrentFrame();
  return (
    <ThemeProvider theme={baseTheme}>
      <FontGate>
        <AbsoluteFill>
          <GridBackground />
          <div style={{position: 'absolute', left: 60, right: 60, top: 900}}>
            <KaraokeCaption captions={sample} frame={f} fps={30} style={{fontFamily: baseTheme.fonts.arabic, fontWeight: 600, fontSize: 56}} />
          </div>
        </AbsoluteFill>
      </FontGate>
    </ThemeProvider>
  );
};

// Episode configs contain render functions, so they are bound here rather than passed as
// (serialised) composition props.
const InstagramEp01: React.FC = () => <Episode config={instagramEp01} />;

export const Root: React.FC = () => (
  <>
    <Composition id="InstagramEp01" component={InstagramEp01} durationInFrames={instagramEp01.durationInFrames} fps={instagramEp01.fps} width={W} height={H} />
    <Composition id="CaptionEngineTest" component={CaptionTest} durationInFrames={75} fps={30} width={W} height={H} />
  </>
);
