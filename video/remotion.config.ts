import {Config} from '@remotion/cli/config';
import {existsSync} from 'node:fs';

// Output standard: 1080×1920 H.264, yuv420p, high quality (Instagram Reels ready).
Config.setVideoImageFormat('jpeg');
Config.setJpegQuality(95);
Config.setCodec('h264');
Config.setCrf(16);
Config.setX264Preset('slow');
Config.setPixelFormat('yuv420p');
Config.setConcurrency(4);
Config.setChromiumOpenGlRenderer('swangle');

// Reuse the pre-installed Chromium headless shell when present (no browser download needed).
const browser =
  process.env.REMOTION_BROWSER ??
  '/opt/pw-browsers/chromium_headless_shell-1243/chrome-headless-shell-linux64/chrome-headless-shell';
if (existsSync(browser)) Config.setBrowserExecutable(browser);
