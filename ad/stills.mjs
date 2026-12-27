// node stills.mjs outdir frame1 frame2 ...  -> renders selected frames as JPEG (QA / contact sheet)
import {bundle} from '@remotion/bundler';
import {renderStill, selectComposition} from '@remotion/renderer';
import path from 'path';
const [outdir, ...frames] = process.argv.slice(2);
const browserExecutable = '/opt/pw-browsers/chromium_headless_shell-1243/chrome-headless-shell-linux64/chrome-headless-shell';
const serveUrl = await bundle({entryPoint: path.resolve('src/index.ts')});
const composition = await selectComposition({serveUrl, id: 'AlHajjiAd', browserExecutable});
for (const fr of frames) {
  await renderStill({serveUrl, composition, frame: +fr, output: `${outdir}/f${String(fr).padStart(4, '0')}.jpg`, imageFormat: 'jpeg', jpegQuality: 85, browserExecutable});
  process.stdout.write(fr + ' ');
}
