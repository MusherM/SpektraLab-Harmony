import assert from 'node:assert/strict';
import * as fs from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { loadCommonModules } from './helpers/host-ets.mjs';

const run = fs.mkdtempSync(join(tmpdir(), 'spektralab-feedback-'));
let partialWrite = false;
const openDescriptors = new Set();
const fileIo = {
  accessSync: fs.existsSync, statSync: fs.statSync, renameSync: fs.renameSync,
  listFileSync: fs.readdirSync, unlinkSync: fs.unlinkSync,
  readTextSync: path => fs.readFileSync(path, 'utf8'),
  OpenMode: { CREATE: fs.constants.O_CREAT, APPEND: fs.constants.O_APPEND,
    WRITE_ONLY: fs.constants.O_WRONLY, TRUNC: fs.constants.O_TRUNC },
  openSync(path, mode) {
    const fd = fs.openSync(path, mode);
    openDescriptors.add(fd);
    return { fd };
  },
  writeSync(fd, data) {
    if (typeof data === 'string') return fs.writeSync(fd, data);
    const bytes = Buffer.from(data);
    return fs.writeSync(fd, partialWrite ? bytes.subarray(1) : bytes);
  },
  closeSync({ fd }) {
    fs.closeSync(fd);
    openDescriptors.delete(fd);
  },
};
const common = loadCommonModules({
  '@kit.CoreFileKit': { fileIo, fileUri: { getUriFromPath: path => pathToFileURL(path).href } },
  '@kit.ArkTS': { util: { TextEncoder: class { encodeInto(text) { return new TextEncoder().encode(text); } } } },
  '@kit.AbilityKit': { common: {} }, '@kit.BasicServicesKit': { BusinessError: Error },
});
const { AppLog } = await common('AppLog');
try {
  const ctx = { cacheDir: join(run, 'cache') };
  fs.mkdirSync(ctx.cacheDir);
  fs.writeFileSync(join(run, 'spektralab.log'), 'a'.repeat(65536));
  AppLog.start(run);
  AppLog.failure('导入', { code: 9, message: '/private/example.jpg\nextra' });
  const attached = fileURLToPath(AppLog.snapshot(ctx));
  const text = fs.readFileSync(attached, 'utf8');
  assert.ok(text.startsWith('a'.repeat(65536)));
  assert.match(text, /app start[\s\S]+导入 error code=9/);
  assert.doesNotMatch(text, /example.jpg|extra/);
  partialWrite = true;
  assert.throws(() => AppLog.snapshot(ctx), /日志写入不完整/);
  assert.equal(openDescriptors.size, 0);
  partialWrite = false;
  assert.equal(fs.readFileSync(fileURLToPath(AppLog.snapshot(ctx)), 'utf8'), text);
} finally {
  fs.rmSync(run, { recursive: true, force: true });
}
console.log('PASS feedback snapshot, rotated log, redaction, short write and retry');
