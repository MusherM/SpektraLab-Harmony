import assert from 'node:assert/strict';
import * as fs from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { stripTypeScriptTypes } from 'node:module';

const source = fs.readFileSync(new URL('../entry/hvigorfile.ts', import.meta.url), 'utf8');
const code = stripTypeScriptTypes(source.replace(/^import .*;$/gm, '')).replace('export default', 'return');
const config = new Function('hapTasks', 'readFileSync', 'statSync', 'join', code)(
  {}, fs.readFileSync, fs.statSync, join);
const entry = fs.mkdtempSync(join(tmpdir(), 'material-prebuild-'));
const raw = 'src/main/resources/rawfile/';
const library = 'libs/arm64-v8a/libspektralab.so';
function put(name, bytes) {
  const path = join(entry, name);
  fs.mkdirSync(dirname(path), { recursive: true });
  fs.writeFileSync(path, bytes);
}

try {
  const tasks = [];
  for (const plugin of config.plugins) {
    plugin.apply({getNodePath: () => entry, registerTask: task => tasks.push(task)});
  }
  const gate = tasks.find(task => task.postDependencies?.includes('default@PreBuild'));
  assert.ok(gate, 'expected a material check wired to module PreBuild');
  assert.throws(() => gate.run(), /libspektralab\.so/);
  put(library, 'fixture');
  assert.throws(() => gate.run(), /engine-files\.txt/);
  const profiles = ['engine/profiles/film.json', 'engine/profiles/paper.json'];
  put(raw + 'engine-files.txt', profiles.join('\n'));
  put(raw + 'engine-stamp.txt', '1'.repeat(64));
  put(raw + 'stocks.json', JSON.stringify([{id:'film',paper:false},{id:'paper',paper:true}]));
  put(raw + profiles[0], '{}');
  put(raw + profiles[1], '');
  assert.throws(() => gate.run(), /paper\.json/);
  put(raw + profiles[1], '{}');
  gate.run();
  put(raw + 'stocks.json', JSON.stringify([{id:'film',paper:false}]));
  assert.throws(() => gate.run(), /film and paper/);
  console.log('PASS module prebuild rejects missing engine, manifest, empty profile and incomplete catalog');
} finally {
  fs.rmSync(entry, { recursive:true, force:true });
}
