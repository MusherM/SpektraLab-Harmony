import assert from 'node:assert/strict';
import * as nodeFs from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { stripTypeScriptTypes } from 'node:module';

const source = nodeFs.readFileSync(new URL('../entry/src/main/ets/common/BatchAlbumTargets.ets', import.meta.url), 'utf8');
const code = stripTypeScriptTypes(source.replace(/^import .*;\n/gm, '')).replace('export class', 'class');
const root = nodeFs.mkdtempSync(join(tmpdir(), 'batch-album-'));
const journal = new Map();
const store = {
  getAllSync: () => Object.fromEntries(journal),
  getSync: (key, fallback) => journal.get(key) ?? fallback,
  putSync: (key, value) => journal.set(key, value),
  deleteSync: key => journal.delete(key),
  flushSync() {}
};
let created = 0;
const library = {
  async createAsset() {
    const path = join(root, 'asset-' + ++created);
    nodeFs.writeFileSync(path, '');
    return path;
  }
};
const fs = {
  OpenMode: { READ_ONLY: 'r', READ_WRITE: 'r+' },
  openSync: (path, flags) => ({ fd: nodeFs.openSync(path, flags) }),
  open: (path, flags) => fs.openSync(path, flags),
  accessSync: nodeFs.existsSync,
  unlinkSync: nodeFs.unlinkSync,
  closeSync: file => nodeFs.closeSync(file.fd),
  statSync: path => typeof path === 'number' ? nodeFs.fstatSync(path) : nodeFs.statSync(path),
  fsyncSync: nodeFs.fsyncSync,
  truncateSync: nodeFs.ftruncateSync,
  readSync: (fd, buffer, opts) => nodeFs.readSync(fd, new Uint8Array(buffer), 0, opts.length, null),
  lseek() {}, // The copy below always writes at offset zero.
  async copyFile(path, fd) {
    const bytes = nodeFs.readFileSync(path);
    nodeFs.writeSync(fd, bytes, 0, bytes.length, 0);
  }
};
const Album = new Function('preferences', 'fs', 'photoAccessHelper', 'util', 'AppLog',
  code + '\nreturn BatchAlbumTargets;')({ getPreferencesSync: () => store }, fs,
  { PhotoType: { IMAGE: 1 } }, { generateRandomUUID: () => String(created) }, { failure: assert.fail });

try {
  const file = join(root, 'encoded.jpg');
  const bytes = Buffer.alloc(192000, 123);
  nodeFs.writeFileSync(file, bytes);
  // Simulate an interrupted batch with one complete output, one partial write and one empty target.
  const first = new Album({});
  for (let i = 0; i < 3; i++) await first.reserve(i, 'source-' + i, 'photo', 'jpg', library);
  await first.write(0, file);
  first.closeAll();
  nodeFs.writeFileSync(join(root, 'asset-2'), bytes.subarray(0, 98000));

  journal.set('target-broken', '{');
  journal.set('target-empty', 'null');
  journal.set('target-invalid', JSON.stringify({key:'target-invalid', source:12}));
  const recovered = new Album({});
  assert.equal(journal.size, 3);
  const keys = [];
  for (let i = 0; i < 3; i++) {
    await recovered.reserve(i, 'source-' + i, 'photo', 'jpg', library);
    keys.push((await recovered.write(i, file)).key);
    assert.deepEqual(nodeFs.readFileSync(join(root, 'asset-' + (i + 1))), bytes);
  }
  assert.equal(created, 3);
  recovered.finish(keys);
  assert.equal(journal.size, 0);

  // A new export after successful completion is a separate user request.
  const next = new Album({});
  await next.reserve(0, 'source-0', 'photo', 'jpg', library);
  next.closeAll();
  assert.equal(created, 4);
  // A same-size external edit must survive recovery; retry creates a separate asset.
  const foreign = Buffer.from(bytes);
  foreign[66000] ^= 255;
  nodeFs.writeFileSync(join(root, 'asset-4'), foreign);
  const conflict = new Album({});
  await conflict.reserve(0, 'source-0', 'photo', 'jpg', library);
  await assert.rejects(conflict.write(0, file), /已有其他内容/);
  conflict.closeAll();
  assert.deepEqual(nodeFs.readFileSync(join(root, 'asset-4')), foreign);

  // A failed copy must leave an empty, reusable target even after some bytes reached it.
  const failedStage = join(root, 'batch-stage-00000000-0000-0000-0000-000000000002.jpg');
  nodeFs.copyFileSync(file, failedStage);
  const retry = new Album({cacheDir:root});
  await retry.reserve(0, 'source-0', 'photo', 'jpg', library, 'old quality');
  const copy = fs.copyFile;
  fs.copyFile = async (_, fd) => {
    nodeFs.writeSync(fd, bytes.subarray(0, 80000));
    throw new Error('storage full');
  };
  await assert.rejects(retry.write(0, failedStage), /storage full/);
  assert.equal(nodeFs.statSync(join(root, 'asset-5')).size, 0);
  assert.deepEqual(retry.retainedStages(), []);
  assert.equal(nodeFs.existsSync(failedStage), false);
  retry.closeAll();
  fs.copyFile = copy;
  const restarted = new Album({});
  await restarted.reserve(0, 'source-0', 'photo', 'jpg', library, 'new quality');
  restarted.finish([(await restarted.write(0, file)).key]);
  assert.equal(created, 5);
  assert.deepEqual(nodeFs.readFileSync(join(root, 'asset-5')), bytes);
  assert.equal(journal.size, 0);
  // A stochastic re-render can differ from the first print. Resume the staged bytes.
  const original = join(root, 'batch-stage-00000000-0000-0000-0000-000000000001.jpg');
  nodeFs.copyFileSync(file, original);
  const previous = new Album({cacheDir:root});
  await previous.reserve(0, 'grain', 'grain', 'jpg', library, 'settings');
  await previous.write(0, original);
  assert.deepEqual(previous.retainedStages(), [original]);
  nodeFs.writeFileSync(file, foreign);
  const resume = new Album({cacheDir:root});
  await resume.reserve(0, 'grain', 'grain', 'jpg', library, 'settings');
  resume.finish([(await resume.write(0, file)).key]);
  assert.equal(created, 6);
  assert.deepEqual(nodeFs.readFileSync(join(root,'asset-6')), bytes);
  assert.equal(nodeFs.existsSync(original), false);
  console.log('PASS: batch album recovery reuses complete, partial and empty destinations');
} finally {
  nodeFs.rmSync(root, { recursive: true, force: true });
}
