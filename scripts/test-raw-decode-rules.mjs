import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';

const source = readFileSync(new URL('../entry/src/main/ets/common/RawDecodeRules.ets', import.meta.url), 'utf8');
const { rawDecodeHint, keepsRawReason } = await import(
  'data:text/javascript;base64,' + Buffer.from(stripTypeScriptTypes(source)).toString('base64'));

// Messages produced by native/raw_decode.cpp when the bundled LibRaw cannot
// decode a Nikon HE/HE* NEF. The model prefix and the LibRaw version come from
// the decoder and do not affect the match.
const heFailures = [
  'RAW unpack (Z6_3): Nikon HE/HE* RAW could not be decoded by bundled LibRaw 0.23.0-Snapshot202611 (Unsupported file format or not RAW file)',
  'RAW unpack (Z 9): Nikon HE/HE* RAW could not be decoded by bundled LibRaw 0.23.0-Snapshot202611 (File is corrupt)',
  'RAW unpack (Z 8): Nikon HE/HE* RAW could not be decoded by bundled LibRaw 0.22.2-Release (Unsupported file format or not RAW file)'
];
for (const message of heFailures) {
  const hint = rawDecodeHint(message);
  assert.match(hint, /HE\/HE\*/);
  // The hint must give a way to use the photo the user already has.
  assert.match(hint, /导出 JPEG/);
  assert.match(hint, /无损压缩/);
}

for (const message of [
  '',
  'RAW source is truncated before image data',
  'RAW unpack: decoder reported corrupt data',
  'RAW unpack: not enough memory to decode this photo',
  'RAW process: LibRaw rejected camera/as-shot white balance',
  'RAW 预览数据缺失'
]) {
  assert.equal(rawDecodeHint(message), '');
}

// A file whose name carries no RAW suffix falls back to `photo`; a RAW reason
// that names a known cause must still reach the user.
assert.equal(keepsRawReason(false, heFailures[0]), true);
assert.equal(keepsRawReason(true, 'RAW unpack: decoder reported corrupt data'), true);
assert.equal(keepsRawReason(false, 'RAW unpack: decoder reported corrupt data'), false);
assert.equal(keepsRawReason(false, ''), false);

console.log('PASS raw decode hints');
