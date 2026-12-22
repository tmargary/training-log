import {mkdir, readFile, writeFile} from 'node:fs/promises';

const root = new URL('../', import.meta.url);
const read = path => readFile(new URL(path, root), 'utf8');
const [template, dictionary, locale, exercises, media, records, worker, repDb, language] = await Promise.all([
  'app.html', 'locale.en.json', 'src/client/locale.js', 'src/client/exercises.json', 'src/server/guide-media.json',
  'src/server/workout-records.js', 'src/server/worker.js', 'src/client/repdb-catalog.json', 'src/client/language.js',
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
// Every literal message key must exist. Fully migrated renderers cannot contain
// Armenian source phrases or depend on the post-render legacy translator.
for (const [index, source] of sources.entries()) {
  const file = markers[index][1];
  if (['src/client/workout-summary.js','src/client/library.js'].includes(file)) {
    if (/[\u0531-\u0586]/u.test(source)) {
      throw new Error('Hardcoded Armenian in localized renderer: ' + file);
    }
    for (const [,key] of source.matchAll(/['"]((?:summary|workout|settings|library|nav)\.[a-zA-Z0-9.]+)['"]/g)) requireBilingual(messages,key);
  }
  for (const [,key] of source.matchAll(/\bmessage\(\s*['"]([a-zA-Z0-9.]+)['"]/g)) requireBilingual(messages,key);
  for (const [,key] of source.matchAll(/'((?:progress|nav|nutrition|settings|sync)\.[a-zA-Z.]+)'/g)) requireBilingual(messages,key);
  for (const [,key] of source.matchAll(/(?:\bmessage\('|:\s*'(?=(?:history\.title|planner\.defer|muscle)\.))([a-zA-Z.]+)'/g)) requireBilingual(messages,key);
}
const scriptJson = value => JSON.stringify(value).replaceAll('<','\\u003c');
const catalogueScript = 'const EX = ' + scriptJson(catalogue) + ';\n'
  + 'const REPDB_CATALOG = ' + scriptJson(JSON.parse(repDb)) + ';';
const shellMessages = {
  title:'Մարզման օրագիր', week:'Ընթացիկ շաբաթը', loading:'Բեռնվում է', connecting:'կապ',
  sync:'Պահպանման կարգավիճակ', sections:'Բաժիններ', today:'Այսօր', workout:'Մարզում',
  progress:'Առաջընթաց', food:'nutrition.nutrition', program:'settings.program', library:'nav.library', settings:'settings.settings',
};
for (const [key, source] of Object.entries(shellMessages)) {
  shellMessages[key] = messages[source] ?? {hy:source, en:english[source]};
  requireBilingual(shellMessages,key);
}
let html = template.replace('<!-- shell-messages -->', () =>
  '<script>const SHELL_MESSAGES = ' + scriptJson(shellMessages) + ';</script>'
).replace('<!-- exercise-catalogue -->', () => '<script>\n' + catalogueScript + '</script>');
for (const [index, [marker, path]] of markers.entries()) {
  const tag = path.endsWith('.js') ? 'script' : 'style';
  if (sources[index].toLowerCase().includes('</' + tag)) throw new Error('Unsafe inline source in ' + path);
  html = html.replace(marker, () => '<' + tag + '>\n' + sources[index] + '</' + tag + '>');
}
// Bundle matching dictionaries and runtime with the HTML, avoiding mixed deploy revisions.
// Keep the locale endpoint self-contained for clients with a previously loaded HTML shell.
// These three dictionaries are also consumed by classic exercise and planning scripts.
// Keep their shared lexical bindings available, including when legacy HTML loads /locale.js.
const localeScript = 'const ENGLISH = ' + scriptJson(english) + ';\n'
  + 'const EXERCISE_NAMES = ' + scriptJson(exerciseNames) + ';\n'
  + 'const UI_MESSAGES = ' + scriptJson(messages) + ';\n'
  + '(() => {\nconst SHELL_MESSAGES = ' + scriptJson(shellMessages) + ';\n'
  + language + '\n' + locale + '\n})();';
if (localeScript.toLowerCase().includes('</script')) throw new Error('Unsafe inline locale runtime');
html = html.replace('<!-- locale-runtime -->', () => '<script id="locale-runtime">\n' + localeScript + '</script>');
const result = [
  'const HTML=' + JSON.stringify(html) + ';',
  'const LOCALE_SCRIPT=' + JSON.stringify(localeScript) + ';',
  'const GUIDE_MEDIA=' + JSON.stringify(JSON.parse(media)) + ';',
  records.replace(/^export /gm,''),
  worker,
].join('\n');
await mkdir(new URL('dist/server/', root), {recursive:true});
await writeFile(new URL('dist/server/index.js', root), result);
