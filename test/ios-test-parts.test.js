import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFileSync, readdirSync} from 'node:fs';
import test from 'node:test';

test('every iOS UI test runs in exactly one part', () => {
  const workflow = readFileSync(new URL('../.github/workflows/ios-native.yml', import.meta.url), 'utf8');
  const parts = workflow.match(/part: \[([\d, ]+)\]/)[1].split(',').map(Number);
  assert.match(workflow, new RegExp(`ios-test-part\\.sh \\$\\{\\{ matrix\\.part \\}\\} ${parts.length}\\)`));
  const script = new URL('../.github/scripts/ios-test-part.sh', import.meta.url).pathname;
  const chosen = parts.flatMap(part => execFileSync('bash', [script, String(part), String(parts.length)], {encoding: 'utf8'}).trim().split('\n'));
  const folder = new URL('../ios/AppUITests/', import.meta.url);
  const written = readdirSync(folder).flatMap(file => [...readFileSync(new URL(file, folder), 'utf8').matchAll(/^\s+(?:@MainActor )?func (test\w*)\(/gm)].map(match => match[1]));
  assert.ok(written.length > 50);
  assert.deepEqual(chosen.filter(name => name.includes('UITests/')).map(name => name.split('/')[2]).sort(), written.sort());
  assert.equal(chosen.filter(name => name === '-only-testing:TrainingLogTests').length, 1);
});
