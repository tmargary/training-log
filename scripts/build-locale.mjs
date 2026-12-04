import {readFile, writeFile} from 'node:fs/promises';

const root = new URL('../', import.meta.url);
const worker = new URL('dist/server/index.js', root);
const [html, dictionary, runtime, bundle] = await Promise.all(
  ['app.html', 'locale.en.json', 'scripts/locale.js', 'dist/server/index.js']
    .map(path => readFile(new URL(path, root), 'utf8')),
);

const lines = bundle.split('\n');
if (!lines[0].startsWith('const HTML=') || !lines[1].startsWith('const LOCALE_SCRIPT=')) {
  throw new Error('Unexpected Worker bundle layout');
}
const script = 'const ENGLISH = ' + JSON.stringify(JSON.parse(dictionary)) + ';\n' + runtime;
lines[0] = 'const HTML=' + JSON.stringify(html) + ';';
lines[1] = 'const LOCALE_SCRIPT=' + JSON.stringify(script) + ';';
await writeFile(worker, lines.join('\n'));
