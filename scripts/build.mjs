import {mkdir, readFile, writeFile} from 'node:fs/promises';

const root = new URL('../', import.meta.url);
const read = path => readFile(new URL(path, root), 'utf8');
const [template, dictionary, locale, exercises, media, records, worker] = await Promise.all([
  'app.html', 'locale.en.json', 'scripts/locale.js', 'src/client/exercises.json', 'src/server/guide-media.json',
  'src/server/workout-records.js', 'src/server/worker.js',
].map(read));

// Preserve the execution order of classic scripts and the single-Worker deployment format.
const markers = [...template.matchAll(/<!-- inline:(src\/client\/[a-z-]+\.(?:css|js)) -->/g)];
const sources = await Promise.all(markers.map(([, path]) => read(path)));
const {exerciseNames, messages, ...english} = JSON.parse(dictionary);
const catalogue = JSON.parse(exercises);
function requireBilingual(entries, key){
  const pair = entries[key];
  if (!pair?.en?.trim() || !pair?.hy?.trim() || /[\u0531-\u0586]/u.test(pair.en) || !/[\u0531-\u0586]/u.test(pair.hy)) {
    throw new Error('Missing or invalid English/Armenian translations for ' + key);
  }
  const fields = text => [...text.matchAll(/\{([a-zA-Z]+)\}/g)].map(([,field]) => field).sort().join(',');
  if (fields(pair.en) !== fields(pair.hy)) throw new Error('Mismatched message fields for ' + key);
}
for (const key of Object.keys(messages)) requireBilingual(messages,key);
for (const id of Object.keys(catalogue)) requireBilingual(exerciseNames,id);
for (const source of sources) {
  for (const [,key] of source.matchAll(/'((?:health|progress|nav|nutrition|settings|sync)\.[a-zA-Z.]+)'/g)) requireBilingual(messages,key);
  for (const [,key] of source.matchAll(/(?:\bmessage\('|:\s*'(?=(?:history\.title|planner\.defer|muscle)\.))([a-zA-Z.]+)'/g)) requireBilingual(messages,key);
}
const catalogueScript = 'const EX = ' + JSON.stringify(catalogue).replaceAll('<','\\u003c') + ';';
let html = template.replace('<!-- exercise-catalogue -->', () => '<script>\n' + catalogueScript + '</script>');
for (const [index, [marker, path]] of markers.entries()) {
  const tag = path.endsWith('.js') ? 'script' : 'style';
  if (sources[index].toLowerCase().includes('</' + tag)) throw new Error('Unsafe inline source in ' + path);
  html = html.replace(marker, () => '<' + tag + '>\n' + sources[index] + '</' + tag + '>');
}
const localeScript = 'const ENGLISH = ' + JSON.stringify(english) + ';\n'
  + 'const EXERCISE_NAMES = ' + JSON.stringify(exerciseNames) + ';\n'
  + 'const UI_MESSAGES = ' + JSON.stringify(messages) + ';\n' + locale;
const result = [
  'const HTML=' + JSON.stringify(html) + ';',
  'const LOCALE_SCRIPT=' + JSON.stringify(localeScript) + ';',
  'const GUIDE_MEDIA=' + JSON.stringify(JSON.parse(media)) + ';',
  records.replace(/^export /gm,''),
  worker,
].join('\n');
await mkdir(new URL('dist/server/', root), {recursive:true});
await writeFile(new URL('dist/server/index.js', root), result);
