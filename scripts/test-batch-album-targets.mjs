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

  const recovered = new Album({});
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
  console.log('PASS: batch album recovery reuses complete, partial and empty destinations');
} finally {
  nodeFs.rmSync(root, { recursive: true, force: true });
}
