import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';

const source = readFileSync(new URL('../entry/src/main/ets/common/ExportFormat.ets', import.meta.url), 'utf8');
const { exportMime, exportExtension } = await import('data:text/javascript;base64,' +
  Buffer.from(stripTypeScriptTypes(source)).toString('base64'));
for (const [choice, support, mime, extension] of [
  ['JPEG', ['image/jpeg'], 'image/jpeg', 'jpg'],
  ['PNG', ['image/png'], 'image/png', 'png'],
  ['HEIF', ['image/heif'], 'image/heif', 'heic'],
  ['HEIF', ['image/heif', 'image/heic'], 'image/heic', 'heic'],
]) {
  assert.equal(exportMime(choice, support), mime);
  assert.equal(exportExtension(mime), extension);
}
for (const choice of ['HEIF', 'PNG']) {
  assert.throws(() => exportMime(choice, ['image/jpeg']), /不支持/);
}
console.log('PASS export encoder capabilities and file extensions');
