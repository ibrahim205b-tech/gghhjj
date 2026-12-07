// Downloads the system fonts into public/fonts and writes a manifest consumed by src/theme/fonts.ts.
// Run once per machine: `npm run fonts`. Fonts are then served locally (no network at render time).
import {mkdir, writeFile} from 'node:fs/promises';
import path from 'node:path';

const FAMILIES = [
  {family: 'IBM Plex Sans Arabic', query: 'IBM+Plex+Sans+Arabic:wght@300;400;500;600;700'},
  {family: 'Jost', query: 'Jost:wght@300;400;500;600;700'},
];
const UA = 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36';
const outDir = path.resolve('public/fonts');
await mkdir(outDir, {recursive: true});
const manifest = [];
for (const {family, query} of FAMILIES) {
  const css = await (await fetch(`https://fonts.googleapis.com/css2?family=${query}&display=block`, {headers: {'User-Agent': UA}})).text();
  for (const m of css.matchAll(/\/\* ([\w-]+) \*\/\s*@font-face\s*{([^}]+)}/g)) {
    const [, subset, b] = m;
    const weight = b.match(/font-weight:\s*(\d+)/)[1];
    const url = b.match(/url\((https:[^)]+)\)/)[1];
    const range = (b.match(/unicode-range:\s*([^;]+);/) || [])[1];
    const file = `${family.replace(/\s+/g, '')}-${weight}-${subset}.woff2`;
    const buf = Buffer.from(await (await fetch(url, {headers: {'User-Agent': UA}})).arrayBuffer());
    await writeFile(path.join(outDir, file), buf);
    manifest.push({family, weight, file: `fonts/${file}`, unicodeRange: range});
  }
}
await writeFile(path.join(outDir, 'manifest.json'), JSON.stringify(manifest, null, 2));
console.log(`Saved ${manifest.length} font files to ${outDir}`);
