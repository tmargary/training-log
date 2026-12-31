import assert from 'node:assert/strict';
import {readFileSync, readdirSync} from 'node:fs';
import test from 'node:test';

// GitHub builds without signing, so nothing on it notices a capability that only a real phone checks.
const read = path => readFileSync(new URL('../ios/' + path, import.meta.url), 'utf8');
const project = read('project.yml');
const target = name => project.split(new RegExp(`^  ${name}:$`, 'm'))[1].split(/^  \w+:$/m)[0];

test('the app asks for the capabilities it uses', () => {
  const app = target('TrainingLog');
  assert.match(app, /com\.apple\.developer\.healthkit: true/);
  assert.match(read('TrainingLog.entitlements'), /<key>com\.apple\.developer\.healthkit<\/key>\s*<true\/>/);
  assert.match(app, /INFOPLIST_KEY_NSSupportsLiveActivities: YES/);
  assert.match(app, /- target: TrainingLogWidgets/);
});

test('the widget belongs to the app', () => {
  const id = name => target(name).match(/PRODUCT_BUNDLE_IDENTIFIER: (\S+)/)[1];
  assert.ok(id('TrainingLogWidgets').startsWith(id('TrainingLog') + '.'));
  assert.match(target('TrainingLogWidgets'), /NSExtensionPointIdentifier: com\.apple\.widgetkit-extension/);
});

test('the Info.plist files in the repository match the project', () => {
  for (const [name, file] of [['TrainingLog', 'Shared/App-Info.plist'], ['TrainingLogWidgets', 'Widgets/Info.plist']]) {
    const plist = read(file), keys = target(name).split('properties:')[1].split(/^    \w+:/m)[0].matchAll(/^ {8}(\w+):/gm);
    for (const [, key] of keys) assert.ok(plist.includes(`<key>${key}</key>`), `${file} lacks ${key}`);
  }
});

test('no page opens from a section', () => {
  // SwiftUI puts such a modifier on every row, so the rows open the page several times and close each other's.
  const folder = new URL('../ios/App/', import.meta.url);
  for (const file of readdirSync(folder).filter(name => name.endsWith('.swift'))) {
    const lines = read('App/' + file).split('\n'), indent = line => line.length - line.trimStart().length;
    lines.forEach((line, index) => {
      if (!/^\s*\.(sheet|fullScreenCover|popover|confirmationDialog|alert|task)\b/.test(line)) return;
      const owner = lines.slice(0, index).findLast(other => other.trim() && indent(other) <= indent(line) && !/^\s*([.})]|\/\/)/.test(other));
      assert.doesNotMatch(owner, /^\s*(return )?Section\b/, `${file}:${index + 1}`);
    });
  }
});

test('what the app gives the system is reported when it fails', () => {
  // A failure that only reaches the log looks like a feature that quietly stopped working.
  const files = readdirSync(new URL('../ios/App/', import.meta.url)).filter(name => name.endsWith('.swift'));
  for (const file of files) {
    const lines = read('App/' + file).split('\n');
    lines.forEach((line, index) => {
      if (!line.includes('logger.error(') || line.includes('Health is not followed')) return;
      const around = lines.slice(Math.max(0, index - 3), index + 4).join('\n');
      assert.match(around, /status = \.failed|UserDefaults\.standard\.set\(/, `${file}:${index + 1} only writes to the log`);
    });
  }
});
