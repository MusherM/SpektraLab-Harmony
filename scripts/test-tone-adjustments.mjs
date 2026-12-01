import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';

const source = readFileSync(new URL('../entry/src/main/ets/common/ToneAdjustments.ets', import.meta.url), 'utf8');
const {
  TONE_MIN,
  TONE_MAX,
  DEFAULT_TONE_VALUES,
  normalizeToneValue,
  normalizeToneValues,
  hasToneAdjustments,
  toneValuesEqual,
  toneCacheKey,
  formatToneValue,
  buildToneColorMatrix,
  applyToneToRgbaBuffer
} = await import('data:text/javascript;base64,' +
  Buffer.from(stripTypeScriptTypes(source)).toString('base64'));

// 1. Bounds, normalization, and formatting
assert.equal(TONE_MIN, -100);
assert.equal(TONE_MAX, 100);
assert.deepEqual(DEFAULT_TONE_VALUES, [0, 0, 0]);
assert.equal(normalizeToneValue(0), 0);
assert.equal(normalizeToneValue(-0), 0);
assert.equal(normalizeToneValue(Number.NaN), 0);
assert.equal(normalizeToneValue(150), 100);
assert.equal(normalizeToneValue(-150), -100);
assert.equal(normalizeToneValue(24.6), 25);
assert.equal(normalizeToneValue(-18.4), -18);
assert.deepEqual(normalizeToneValues([12.2, -8.7]), [12, -9, 0]);

assert.equal(hasToneAdjustments([0, 0, 0]), false);
assert.equal(hasToneAdjustments([1, 0, 0]), true);
assert.equal(hasToneAdjustments([0, -1, 0]), true);
assert.equal(hasToneAdjustments([0, 0, -100]), true);
assert.equal(toneValuesEqual([10, -20, 0], [10.2, -19.8, -0]), true);
assert.equal(toneValuesEqual([10, 0, 0], [11, 0, 0]), false);
assert.equal(toneCacheKey([0, 0, 0]), '');
assert.equal(toneCacheKey([24, -18, 0]), '24,-18,0');

// Copywriter-finalized display format: +24 / 0 / -18
assert.equal(formatToneValue(24), '+24');
assert.equal(formatToneValue(0), '0');
assert.equal(formatToneValue(-18), '-18');
assert.equal(formatToneValue(100), '+100');
assert.equal(formatToneValue(-100), '-100');

// 2. Neutral (0, 0, 0) preserves pixels bit-for-bit
const samplePixels = new Uint8Array([
  128, 128, 128, 255,  // mid-gray
  200, 120, 60, 255,   // warm orange
  60, 120, 200, 255,   // cool blue
  40, 40, 40, 255,     // dark gray
  215, 215, 215, 255,  // light gray
  180, 90, 130, 180    // semi-transparent pixel (alpha must be preserved)
]);
const identityBuf = samplePixels.slice().buffer;
assert.equal(applyToneToRgbaBuffer(identityBuf, 0, 0, 0), false);
assert.deepEqual(new Uint8Array(identityBuf), samplePixels);

const idMatrix = buildToneColorMatrix(0, 0, 0);
assert.deepEqual(idMatrix, [
  1, 0, 0, 0, 0,
  0, 1, 0, 0, 0,
  0, 0, 1, 0, 0,
  0, 0, 0, 1, 0
]);

// 3. Temperature: warm (+80) raises R and lowers B; cool (-80) lowers R and raises B, keeping mid-gray luma stable
const warmBuf = samplePixels.slice().buffer;
assert.equal(applyToneToRgbaBuffer(warmBuf, 80, 0, 0), true);
const warmPx = new Uint8Array(warmBuf);
assert.ok(warmPx[0] > 128 && warmPx[2] < 128, `warm gray should shift R up / B down, got ${warmPx[0]},${warmPx[1]},${warmPx[2]}`);
const warmLuma = 0.2126 * warmPx[0] + 0.7152 * warmPx[1] + 0.0722 * warmPx[2];
assert.ok(Math.abs(warmLuma - 128) <= 3, `warm luma should stay near 128, got ${warmLuma}`);
assert.equal(warmPx[23], 180, 'alpha channel must stay unchanged');

const coolBuf = samplePixels.slice().buffer;
assert.equal(applyToneToRgbaBuffer(coolBuf, -80, 0, 0), true);
const coolPx = new Uint8Array(coolBuf);
assert.ok(coolPx[0] < 128 && coolPx[2] > 128, `cool gray should shift R down / B up, got ${coolPx[0]},${coolPx[1]},${coolPx[2]}`);
const coolLuma = 0.2126 * coolPx[0] + 0.7152 * coolPx[1] + 0.0722 * coolPx[2];
assert.ok(Math.abs(coolLuma - 128) <= 3, `cool luma should stay near 128, got ${coolLuma}`);

// 4. Contrast: +100 widens dark-vs-light spread; -100 narrows spread while keeping mid-gray near 128
const highContBuf = samplePixels.slice().buffer;
applyToneToRgbaBuffer(highContBuf, 0, 100, 0);
const highContPx = new Uint8Array(highContBuf);
const origSpread = 215 - 40;
const highSpread = highContPx[16] - highContPx[12];
assert.ok(highSpread > origSpread, `high contrast should widen spread (${highSpread} > ${origSpread})`);
assert.ok(Math.abs(highContPx[0] - 128) <= 2, `mid-gray stays centered on high contrast, got ${highContPx[0]}`);

const lowContBuf = samplePixels.slice().buffer;
applyToneToRgbaBuffer(lowContBuf, 0, -100, 0);
const lowContPx = new Uint8Array(lowContBuf);
const lowSpread = lowContPx[16] - lowContPx[12];
assert.ok(lowSpread < origSpread && lowSpread > 30, `low contrast should soften spread without flattening, got ${lowSpread}`);
assert.ok(Math.abs(lowContPx[0] - 128) <= 2, `mid-gray stays centered on low contrast, got ${lowContPx[0]}`);

// 5. Saturation: -100 produces exact grayscale (R === G === B) even combined with temperature & contrast
const bwBuf = samplePixels.slice().buffer;
applyToneToRgbaBuffer(bwBuf, 60, 40, -100);
const bwPx = new Uint8Array(bwBuf);
for (let i = 0; i < bwPx.length; i += 4) {
  assert.equal(bwPx[i], bwPx[i + 1], `pixel ${i / 4} R !== G in B&W`);
  assert.equal(bwPx[i + 1], bwPx[i + 2], `pixel ${i / 4} G !== B in B&W`);
}

// Saturation +100 boosts chroma on colorful pixel without shifting neutral mid-gray
const vividBuf = samplePixels.slice().buffer;
applyToneToRgbaBuffer(vividBuf, 0, 0, 100);
const vividPx = new Uint8Array(vividBuf);
assert.equal(vividPx[0], 128);
assert.equal(vividPx[1], 128);
assert.equal(vividPx[2], 128);
assert.ok((vividPx[4] - vividPx[6]) > (200 - 60), 'saturation +100 should boost R-B chroma');

console.log('PASS: tone bounds, formatting, neutral identity, warm/cool balance, contrast spread, exact B&W and vivid saturation');
