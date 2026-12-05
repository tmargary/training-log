import {mkdir, readFile, writeFile} from 'node:fs/promises';

const root = new URL('../', import.meta.url);
const read = path => readFile(new URL(path, root), 'utf8');
const [template, dictionary, locale, media, records, worker] = await Promise.all([
  'app.html', 'locale.en.json', 'scripts/locale.js', 'src/server/guide-media.json',
  'src/server/workout-records.js', 'src/server/worker.js',
].map(read));

// Preserve the execution order of classic scripts and the single-Worker deployment format.
const markers = [...template.matchAll(/<!-- inline:(src\/client\/[a-z-]+\.(?:css|js)) -->/g)];
const sources = await Promise.all(markers.map(([, path]) => read(path)));
let html = template;
for (const [index, [marker, path]] of markers.entries()) {
  const tag = path.endsWith('.js') ? 'script' : 'style';
  if (sources[index].toLowerCase().includes('</' + tag)) throw new Error('Unsafe inline source in ' + path);
  html = html.replace(marker, () => '<' + tag + '>\n' + sources[index] + '</' + tag + '>');
}
const localeScript = 'const ENGLISH = ' + JSON.stringify(JSON.parse(dictionary)) + ';\n' + locale;
const result = [
  'const HTML=' + JSON.stringify(html) + ';',
  'const LOCALE_SCRIPT=' + JSON.stringify(localeScript) + ';',
  'const GUIDE_MEDIA=' + JSON.stringify(JSON.parse(media)) + ';',
  records.replace(/^export /gm,''),
  worker,
].join('\n');
await mkdir(new URL('dist/server/', root), {recursive:true});
await writeFile(new URL('dist/server/index.js', root), result);
