import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';

const toneSource = readFileSync(new URL('../entry/src/main/ets/common/ToneAdjustments.ets', import.meta.url), 'utf8');
const toneModuleUrl = 'data:text/javascript;base64,' + Buffer.from(stripTypeScriptTypes(toneSource)).toString('base64');

const source = readFileSync(new URL('../entry/src/main/ets/common/BatchRules.ets', import.meta.url), 'utf8')
  .replace('./ToneAdjustments', toneModuleUrl);
const {
  BATCH_MAX_PHOTOS,
  DEFAULT_BATCH_VALUES,
  defaultSyncOptions,
  createBatchPhoto,
  applyStockPickToItem,
  applyAdjustmentToItem,
  applyToneToItem,
  applyBorderToItem,
  resetBatchPhoto,
  applySyncFromSource,
  hasBatchTone,
  canExportBatchItem,
  mergeBatchUris,
  nextActiveIndexAfterRemoval,
  summarizeBatchExport,
  countUnsavedPhotos,
  shouldLiveSyncAdjustment
} = await import('data:text/javascript;base64,' +
  Buffer.from(stripTypeScriptTypes(source)).toString('base64'));

const cacheSource = readFileSync(new URL('../entry/src/main/ets/common/BatchCacheRules.ets', import.meta.url), 'utf8');
const {
  BATCH_PRELOAD_MAX_AHEAD,
  BATCH_HOT_PIN_WINDOW,
  BATCH_HOT_RAM_CACHE_COUNT,
  BATCH_PRECOMPUTE_MAX_UNCOMPACTED,
  BATCH_PRECOMPUTE_RAW_MAX_UNCOMPACTED,
  BATCH_PRECOMPUTE_PHOTO_DECODE_CONCURRENCY,
  BATCH_PRECOMPUTE_RAW_DECODE_CONCURRENCY,
  BATCH_PRECOMPUTE_RENDER_CONCURRENCY,
  BATCH_PRECOMPUTE_POSTPROCESS_CONCURRENCY,
  BATCH_STAGE_CACHE_MAX_ITEMS,
  BATCH_STAGE_CACHE_MAX_BYTES,
  LruCacheIndex,
  estimatePixelMapBytes,
  geometryCacheKey,
  renderCacheKey,
  tonedCacheKey,
  framingCacheKey,
  framedCacheKey,
  computeExpectedCacheKeys,
  resolveFinalCacheLayer,
  isFinalLayerReady,
  isSnapshotCompacted,
  evaluatePhotoCacheReadiness,
  isPhotoFullyPrecomputed,
  resolveBrowseDirection,
  directionalNeighborIndices,
  planPrecomputeCandidates,
  preloadCandidateIndices
} = await import('data:text/javascript;base64,' +
  Buffer.from(stripTypeScriptTypes(cacheSource)).toString('base64'));

assert.equal(BATCH_MAX_PHOTOS, 20);

const DEFAULT_FILM = 'kodak_portra_400';
const DEFAULT_PAPER = 'kodak_portra_endura';

const films = [
  { id: '', name: '未选中', paper: false, group: '', reversal: false, monochrome: false, targetPrint: DEFAULT_PAPER },
  { id: 'kodak_gold_200', name: 'Kodak Gold 200', paper: false, group: 'Color Negative', reversal: false, monochrome: false, targetPrint: DEFAULT_PAPER },
  { id: 'kodak_portra_400', name: 'Kodak Portra 400', paper: false, group: 'Color Negative', reversal: false, monochrome: false, targetPrint: DEFAULT_PAPER },
  { id: 'ilford_hp5_plus_400', name: 'Ilford HP5 Plus 400', paper: false, group: 'Black & White', reversal: false, monochrome: true, targetPrint: 'ilford_multigrade_iv_rc' },
  { id: 'fujifilm_velvia_100', name: 'Fujifilm Velvia 100', paper: false, group: 'Slide', reversal: true, monochrome: false, targetPrint: DEFAULT_PAPER }
];

const papers = [
  { id: '', name: '未选中', paper: true, group: '', reversal: false, monochrome: false, targetPrint: DEFAULT_PAPER },
  { id: 'kodak_portra_endura', name: 'Portra Endura', paper: true, group: 'Color', reversal: false, monochrome: false, targetPrint: DEFAULT_PAPER },
  { id: 'kodak_2393', name: 'Vision Premier 2393', paper: true, group: 'Print', reversal: false, monochrome: false, targetPrint: DEFAULT_PAPER },
  { id: 'ilford_multigrade_iv_rc', name: 'Multigrade IV RC', paper: true, group: 'B&W', reversal: false, monochrome: true, targetPrint: 'ilford_multigrade_iv_rc' }
];

// 1. mergeBatchUris deduplication & cap truncation
const merged1 = mergeBatchUris(
  ['file://1.jpg', 'file://2.jpg'],
  ['file://2.jpg', 'file://3.jpg', 'file://3.jpg', 'file://4.jpg'],
  20
);
assert.deepEqual(merged1.added, ['file://3.jpg', 'file://4.jpg']);
assert.equal(merged1.duplicateCount, 2);
assert.equal(merged1.truncatedCount, 0);

const existing18 = Array.from({ length: 18 }, (_, i) => `file://${i}.jpg`);
const mergedCap = mergeBatchUris(existing18, ['file://a.jpg', 'file://b.jpg', 'file://c.jpg', 'file://1.jpg']);
assert.deepEqual(mergedCap.added, ['file://a.jpg', 'file://b.jpg']);
assert.equal(mergedCap.duplicateCount, 1);
assert.equal(mergedCap.truncatedCount, 1);

// 2. applyStockPickToItem: auto-pairing & preserving per-photo exposure/grain/border/geometry
const p1 = createBatchPhoto('p1', 'file://a.dng', 'IMG_01.DNG', DEFAULT_PAPER);
assert.equal(p1.linear, true);
assert.equal(p1.dirty, false);

const p2 = createBatchPhoto('p2', 'file://b.jpg', 'IMG_02.JPG', DEFAULT_PAPER, 'kodak_gold_200', 'kodak_2393', false);
assert.equal(p2.linear, false);
assert.equal(p2.dirty, true);
p2.values = [0.7, 1.4, 1.2, 3.0];
p2.borderId = 'studio-wide';
p2.geometry = { angle: 90, ratio: '4:3', left: 0.1, top: 0.1, right: 0.9, bottom: 0.9 };
p2.exported = true;

// Switching film to Portra 400 keeps paper, exposure, grain, border, and geometry intact
assert.equal(applyStockPickToItem(p2, films[2], films, papers, DEFAULT_FILM, DEFAULT_PAPER), true);
assert.equal(p2.film, 'kodak_portra_400');
assert.equal(p2.paper, 'kodak_2393');
assert.deepEqual(p2.values, [0.7, 1.4, 1.2, 3.0]);
assert.equal(p2.borderId, 'studio-wide');
assert.equal(p2.geometry.angle, 90);
assert.equal(p2.geometry.ratio, '4:3');
assert.equal(p2.exported, false);

// Switching to B&W film auto-pairs monochrome paper while remembering lastColorPaper
assert.equal(applyStockPickToItem(p2, films[3], films, papers, DEFAULT_FILM, DEFAULT_PAPER), true);
assert.equal(p2.paper, 'ilford_multigrade_iv_rc');
assert.equal(p2.lastColorPaper, 'kodak_2393');

// Attempting to apply color paper to B&W photo is safely skipped
assert.equal(applyStockPickToItem(p2, papers[1], films, papers, DEFAULT_FILM, DEFAULT_PAPER), false);
assert.equal(p2.paper, 'ilford_multigrade_iv_rc');

// Switching back to color film restores lastColorPaper
assert.equal(applyStockPickToItem(p2, films[1], films, papers, DEFAULT_FILM, DEFAULT_PAPER), true);
assert.equal(p2.paper, 'kodak_2393');

// Reversal film keeps compatible state and rejects direct paper change
assert.equal(applyStockPickToItem(p2, films[4], films, papers, DEFAULT_FILM, DEFAULT_PAPER), true);
assert.equal(applyStockPickToItem(p2, papers[1], films, papers, DEFAULT_FILM, DEFAULT_PAPER), false);

// Selecting paper on an unedited photo assigns default film (or mono film for mono paper)
assert.equal(applyStockPickToItem(p1, papers[3], films, papers, DEFAULT_FILM, DEFAULT_PAPER), true);
assert.equal(p1.film, 'ilford_hp5_plus_400');
assert.equal(p1.paper, 'ilford_multigrade_iv_rc');

// Clearing materials resets values to default while keeping border & geometry
assert.equal(applyStockPickToItem(p2, films[0], films, papers, DEFAULT_FILM, DEFAULT_PAPER), true);
assert.equal(p2.film, '');
assert.equal(p2.paper, '');
assert.deepEqual(p2.values, DEFAULT_BATCH_VALUES);
assert.equal(p2.borderId, 'studio-wide');
assert.equal(p2.geometry.angle, 90);
assert.equal(p2.dirty, true);

// 3. applyAdjustmentToItem: single-slider delta sync; ignored when no materials
assert.equal(applyAdjustmentToItem(p2, 0, 1.2), false);
assert.equal(applyAdjustmentToItem(p1, 1, 1.8), true);
assert.deepEqual(p1.values, [0, 1.8, 1, 1]);
assert.equal(applyAdjustmentToItem(p1, 1, 1.8), false);

// 4. applyBorderToItem: updates borderId without overwriting geometry or materials
assert.equal(applyBorderToItem(p1, 'film-rail'), true);
assert.equal(p1.borderId, 'film-rail');
assert.equal(p1.film, 'ilford_hp5_plus_400');
assert.equal(p1.geometry.angle, 0);

// 5. applySyncFromSource: defaults, selective checkboxes, decoded & undecoded cropRatio
const defaults = defaultSyncOptions();
assert.deepEqual(defaults, { materials: true, tone: true, effects: true, exposure: false, border: true, cropRatio: false });

const src = createBatchPhoto('src', 'file://src.jpg', 'SRC.JPG', DEFAULT_PAPER, 'kodak_gold_200', 'kodak_portra_endura', false);
src.values = [1.1, 1.5, 0.8, 4.0];
src.tone = [32, -15, -100];
src.borderId = '02-10';
src.geometry = { angle: 180, ratio: '4:3', left: 0.1, top: 0, right: 0.9, bottom: 1 };

const decodedTarget = createBatchPhoto('t1', 'file://t1.jpg', 'T1.JPG', DEFAULT_PAPER);
decodedTarget.widthPx = 3000;
decodedTarget.heightPx = 4000;
decodedTarget.rawRotation = 90; // rotated -> display is 4000x3000 (aspect 4/3)
decodedTarget.values = [-0.5, 1.0, 1.0, 1.0];
decodedTarget.geometry = { angle: 90, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1 };

let capturedAspect = 0;
let capturedAngle = -1;
const mockSelectRatio = (g, ratio, aspect) => {
  capturedAspect = aspect;
  capturedAngle = g.angle;
  return { angle: g.angle, ratio, left: 0.05, top: 0.05, right: 0.95, bottom: 0.95 };
};

// Default selective sync: copies materials, tone, effects, border; preserves target's exposure (-0.5) & geometry
assert.equal(applySyncFromSource(src, decodedTarget, defaultSyncOptions(), mockSelectRatio), true);
assert.equal(decodedTarget.film, 'kodak_gold_200');
assert.equal(decodedTarget.paper, 'kodak_portra_endura');
assert.deepEqual(decodedTarget.values, [-0.5, 1.5, 0.8, 4.0]);
assert.deepEqual(decodedTarget.tone, [32, -15, -100]);
assert.equal(decodedTarget.borderId, '02-10');
assert.equal(decodedTarget.geometry.angle, 90);
assert.equal(decodedTarget.geometry.ratio, 'free');

// Syncing exposure + cropRatio onto decoded target preserves target's angle (90) and passes computed display aspect
assert.equal(
  applySyncFromSource(src, decodedTarget, { materials: false, tone: false, effects: false, exposure: true, border: false, cropRatio: true }, mockSelectRatio),
  true
);
assert.equal(decodedTarget.values[0], 1.1);
assert.equal(decodedTarget.geometry.angle, 90);
assert.equal(decodedTarget.geometry.ratio, '4:3');
assert.equal(capturedAngle, 90);
assert.ok(Math.abs(capturedAspect - 0.75) < 1e-9);

// Syncing cropRatio onto undecoded target stores pendingCropRatio without clobbering angle
const undecodedTarget = createBatchPhoto('t2', 'file://t2.dng', 'T2.DNG', DEFAULT_PAPER);
undecodedTarget.geometry.angle = 270;
assert.equal(
  applySyncFromSource(src, undecodedTarget, { materials: true, tone: false, effects: false, exposure: false, border: false, cropRatio: true }, mockSelectRatio),
  true
);
assert.equal(undecodedTarget.pendingCropRatio, '4:3');
assert.equal(undecodedTarget.geometry.angle, 270);
assert.deepEqual(undecodedTarget.tone, [0, 0, 0]);

// 5b. applyToneToItem: works without materials, syncs single slider only, enables non-RAW export, clears dirty when returned to 0
const toneOnlyJpg = createBatchPhoto('tj', 'file://tj.jpg', 'TJ.JPG', DEFAULT_PAPER);
assert.equal(hasBatchTone(toneOnlyJpg), false);
assert.equal(canExportBatchItem(toneOnlyJpg), false);
assert.equal(applyToneToItem(toneOnlyJpg, 0, 45), true);
assert.deepEqual(toneOnlyJpg.tone, [45, 0, 0]);
assert.equal(hasBatchTone(toneOnlyJpg), true);
assert.equal(toneOnlyJpg.dirty, true);
assert.equal(canExportBatchItem(toneOnlyJpg), true);
assert.equal(applyToneToItem(toneOnlyJpg, 1, -20), true);
assert.deepEqual(toneOnlyJpg.tone, [45, -20, 0]);
// Resetting only temperature leaves contrast intact
assert.equal(applyToneToItem(toneOnlyJpg, 0, 0), true);
assert.deepEqual(toneOnlyJpg.tone, [0, -20, 0]);
assert.equal(toneOnlyJpg.dirty, true);
// Resetting contrast back to 0 clears dirty when no other edits exist
assert.equal(applyToneToItem(toneOnlyJpg, 1, 0), true);
assert.deepEqual(toneOnlyJpg.tone, [0, 0, 0]);
assert.equal(toneOnlyJpg.dirty, false);
assert.equal(canExportBatchItem(toneOnlyJpg), false);

// RAW without film still cannot export even with tone adjustments
const toneOnlyRaw = createBatchPhoto('tr', 'file://tr.dng', 'TR.DNG', DEFAULT_PAPER);
assert.equal(applyToneToItem(toneOnlyRaw, 2, -100), true);
assert.equal(canExportBatchItem(toneOnlyRaw), false);

// tonedCacheKey returns empty string when tone is neutral, composite key otherwise
assert.equal(tonedCacheKey('orig', ''), '');
assert.equal(tonedCacheKey('orig', '24,-18,0'), 'orig|24,-18,0');

// 6. summarizeBatchExport: exportable vs skipped RAW vs skipped unedited vs skipped failed
const rawUnedited = createBatchPhoto('e1', 'file://e1.dng', 'RAW1.DNG', DEFAULT_PAPER);
const jpgUnedited = createBatchPhoto('e2', 'file://e2.jpg', 'JPG2.JPG', DEFAULT_PAPER);
const jpgBorderOnly = createBatchPhoto('e3', 'file://e3.jpg', 'JPG3.JPG', DEFAULT_PAPER);
jpgBorderOnly.borderId = 'film-rail';
jpgBorderOnly.dirty = true;
const rawReady = createBatchPhoto('e4', 'file://e4.arw', 'RAW4.ARW', DEFAULT_PAPER, 'kodak_gold_200', 'kodak_portra_endura');
const failedItem = createBatchPhoto('e5', 'file://e5.jpg', 'ERR5.JPG', DEFAULT_PAPER, 'kodak_gold_200', 'kodak_portra_endura');
failedItem.failedLoad = true;

const summaryAll = summarizeBatchExport([rawUnedited, jpgUnedited, jpgBorderOnly, rawReady, failedItem]);
assert.deepEqual(summaryAll.targetIndices, [0, 1, 2, 3, 4]);
assert.deepEqual(summaryAll.exportableIndices, [2, 3]);
assert.deepEqual(summaryAll.skippedRawIndices, [0]);
assert.deepEqual(summaryAll.skippedUneditedIndices, [1]);
assert.deepEqual(summaryAll.skippedFailedIndices, [4]);

const summarySubset = summarizeBatchExport([rawUnedited, jpgUnedited, jpgBorderOnly, rawReady, failedItem], [3, 0, 3]);
assert.deepEqual(summarySubset.targetIndices, [0, 3]);
assert.deepEqual(summarySubset.exportableIndices, [3]);
assert.deepEqual(summarySubset.skippedRawIndices, [0]);

// 7. nextActiveIndexAfterRemoval
assert.equal(nextActiveIndexAfterRemoval(2, 5, [0, 1]), 0);
assert.equal(nextActiveIndexAfterRemoval(1, 4, [1]), 1);
assert.equal(nextActiveIndexAfterRemoval(2, 3, [2]), 1);
assert.equal(nextActiveIndexAfterRemoval(0, 2, [0, 1]), -1);

// 8. countUnsavedPhotos & resetBatchPhoto
assert.equal(countUnsavedPhotos([rawUnedited, jpgBorderOnly, rawReady]), 2);
resetBatchPhoto(rawReady, DEFAULT_PAPER);
assert.equal(rawReady.dirty, false);
assert.equal(rawReady.film, '');
assert.equal(countUnsavedPhotos([rawUnedited, jpgBorderOnly, rawReady]), 1);

// 9. shouldLiveSyncAdjustment: exposure (0) stays per-photo; grain/halation/glare (1..3) link across roll
assert.equal(shouldLiveSyncAdjustment(0), false);
assert.equal(shouldLiveSyncAdjustment(1), true);
assert.equal(shouldLiveSyncAdjustment(2), true);
assert.equal(shouldLiveSyncAdjustment(3), true);
assert.equal(shouldLiveSyncAdjustment(-1), false);
assert.equal(shouldLiveSyncAdjustment(4), false);

// 10. BatchCacheRules: cache keys, LRU eviction with active pin, and preload priority ordering
assert.equal(BATCH_STAGE_CACHE_MAX_ITEMS, 2);
assert.equal(BATCH_STAGE_CACHE_MAX_BYTES, 48 * 1024 * 1024);
assert.equal(BATCH_HOT_PIN_WINDOW, 1);
assert.equal(BATCH_HOT_RAM_CACHE_COUNT, 1);
assert.equal(BATCH_PRECOMPUTE_MAX_UNCOMPACTED, 1);
assert.equal(BATCH_PRECOMPUTE_RAW_MAX_UNCOMPACTED, 1);
assert.equal(estimatePixelMapBytes(1600, 1000), 6400000);
assert.equal(geometryCacheKey({ angle: 0, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1 }), 'full');
assert.notEqual(geometryCacheKey({ angle: 90, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1 }), 'full');
assert.equal(renderCacheKey('', DEFAULT_PAPER, [0, 1, 1, 1]), '');
assert.equal(
  renderCacheKey('kodak_gold_200', 'kodak_portra_endura', [0.5, 1.2, 1, 2.5]),
  'kodak_gold_200|kodak_portra_endura|0.50,1.20,1.00,2.50'
);
const fMap = new Map();
assert.equal(framingCacheKey('02-10', 0, fMap), 'default');
assert.equal(framedCacheKey('orig', 'full', '', 'Portra 400', 'default'), '');
assert.notEqual(framedCacheKey('orig', 'full', '02-10', 'Portra 400', 'default'), '');

const lru = new LruCacheIndex(3, 100);
lru.touch('p1', 40);
lru.touch('p2', 40);
lru.touch('p3', 30); // total 110 > 100 -> oldest p1 evicted
assert.deepEqual(lru.evictableIds('p3'), ['p1']);
assert.deepEqual(lru.evictableIds('p1'), ['p2']); // pinned p1 skipped
lru.touch('p1', 30); // refresh p1 as newest (order: p2, p3, p1; total 100)
assert.deepEqual(lru.evictableIds(), []);
lru.touch('p4', 10); // count 4 > 3 & bytes 110 > 100 -> evict p2
assert.deepEqual(lru.evictableIds('p4'), ['p2']);
lru.remove('p2');
assert.equal(lru.size(), 3);
assert.equal(lru.totalBytes(), 70);
lru.updateBytes('p3', 15);
assert.equal(lru.totalBytes(), 55);

const batch5 = ['p1', 'p2', 'p3', 'p4', 'p5'].map((id) => createBatchPhoto(id, `file://${id}.jpg`, `${id}.jpg`, DEFAULT_PAPER));
batch5[3].failedLoad = true;
const preloadOrder = preloadCandidateIndices(batch5, 2, new Set(['p3']), new Set(['p2']), 4);
// active=2 (p3), right=+1 is index 3 (failedLoad -> skipped), left=-1 is index 1 (inFlight -> skipped),
// right=+2 is index 4 (p5), left=-2 is index 0 (p1)
assert.deepEqual(preloadOrder, [4, 0]);

// 11. Directional prediction & multi-stage precompute planning
assert.equal(BATCH_PRELOAD_MAX_AHEAD, 19);
assert.equal(BATCH_PRECOMPUTE_PHOTO_DECODE_CONCURRENCY, 1);
assert.equal(BATCH_PRECOMPUTE_RAW_DECODE_CONCURRENCY, 1);
assert.equal(BATCH_PRECOMPUTE_RENDER_CONCURRENCY, 1);
assert.equal(BATCH_PRECOMPUTE_POSTPROCESS_CONCURRENCY, 1);

assert.equal(resolveBrowseDirection(-1, 0), 0);
assert.equal(resolveBrowseDirection(2, 2), 0);
assert.equal(resolveBrowseDirection(1, 2), 1);
assert.equal(resolveBrowseDirection(2, 1), -1);
assert.equal(resolveBrowseDirection(1, 5), 1); // forward jump keeps forward momentum
assert.equal(resolveBrowseDirection(5, 1), -1); // reverse jump keeps reverse momentum

// Initial / jump (direction = 0): +1 -> -1 -> +2
assert.deepEqual(directionalNeighborIndices(8, 3, 0, 3), [4, 2, 5]);
assert.deepEqual(directionalNeighborIndices(8, 0, 0, 3), [1, 2, 3]);
// Continuous forward (e.g. 2 -> 3, active=3, dir=+1): +1 -> +2 -> -1
assert.deepEqual(directionalNeighborIndices(8, 3, 1, 3), [4, 5, 2]);
// Continuous reverse (e.g. 4 -> 3, active=3, dir=-1): -1 -> -2 -> +1
assert.deepEqual(directionalNeighborIndices(8, 3, -1, 3), [2, 1, 4]);
// Edge handling at end of roll with forward direction falls back backward cleanly
assert.deepEqual(directionalNeighborIndices(5, 4, 1, 3), [3, 2, 1]);
// Edge handling at start of roll with reverse direction falls back forward cleanly
assert.deepEqual(directionalNeighborIndices(5, 0, -1, 3), [1, 2, 3]);

// Multi-pin LRU protects both active & recently viewed photo during precompute eviction
const multiPinLru = new LruCacheIndex(4, 100);
multiPinLru.touch('p0', 30); // recent
multiPinLru.touch('p1', 30); // old
multiPinLru.touch('p2', 30); // active
multiPinLru.touch('p3', 30); // total 120 > 100
assert.deepEqual(multiPinLru.evictableIdsWithPins(new Set(['p2', 'p0'])), ['p1']);
assert.deepEqual(multiPinLru.evictableIdsWithPins(new Set(['p0', 'p1', 'p2', 'p3']), 1, 20), []);

// Readiness evaluation differentiates decode vs render vs postprocess (tone / crop / border) & key invalidation
const batch7 = ['b0', 'b1', 'b2', 'b3', 'b4', 'b5', 'b6'].map((id) =>
  createBatchPhoto(id, `file://${id}.jpg`, `${id}.jpg`, DEFAULT_PAPER, 'kodak_gold_200', DEFAULT_PAPER)
);
batch7.forEach((photo) => {
  photo.tone = [12, -8, 0];
  photo.borderId = 'studio-wide';
});
const exp = computeExpectedCacheKeys(batch7[4], '12,-8,0', 'Kodak Gold 200');
assert.equal(exp.geometryKey, 'full');
assert.ok(exp.renderKey.startsWith('kodak_gold_200|'));
assert.equal(exp.tonedFullKey, `${exp.renderKey}|12,-8,0`);
assert.ok(exp.framedKey.includes('studio-wide'));

// Undecoded -> decode
const rUndecoded = evaluatePhotoCacheReadiness(batch7[4], undefined, exp);
assert.equal(rUndecoded.decoded, false);
assert.equal(isPhotoFullyPrecomputed(rUndecoded), false);

// Decoded only (no preview yet) -> render
const rDecodedOnly = evaluatePhotoCacheReadiness(batch7[4], {
  croppedOriginalKey: '',
  hasPreview: false,
  previewKey: '',
  croppedPreviewKey: '',
  hasTonedFull: false,
  tonedFullKey: '',
  croppedTonedKey: '',
  hasFramed: false,
  framedKey: ''
}, exp);
assert.equal(rDecodedOnly.decoded, true);
assert.equal(rDecodedOnly.previewReady, false);

// Preview ready, tone/border not yet -> postprocess (must NOT re-render film)
const rPreviewOnly = evaluatePhotoCacheReadiness(batch7[4], {
  croppedOriginalKey: '',
  hasPreview: true,
  previewKey: exp.renderKey,
  croppedPreviewKey: '',
  hasTonedFull: false,
  tonedFullKey: '',
  croppedTonedKey: '',
  hasFramed: false,
  framedKey: ''
}, exp);
assert.equal(rPreviewOnly.previewReady, true);
assert.equal(rPreviewOnly.toneReady, false);
assert.equal(rPreviewOnly.framedReady, false);
assert.equal(isPhotoFullyPrecomputed(rPreviewOnly), false);

// Fully ready (preview + tone + border all match)
const rFull = evaluatePhotoCacheReadiness(batch7[4], {
  croppedOriginalKey: '',
  hasPreview: true,
  previewKey: exp.renderKey,
  croppedPreviewKey: '',
  hasTonedFull: true,
  tonedFullKey: exp.tonedFullKey,
  croppedTonedKey: '',
  hasFramed: true,
  framedKey: exp.framedKey
}, exp);
assert.equal(isPhotoFullyPrecomputed(rFull), true);

// Changing border invalidates framedReady while keeping previewReady & toneReady intact
const expNewBorder = computeExpectedCacheKeys(
  { ...batch7[4], borderId: 'film-rail' },
  '12,-8,0',
  'Kodak Gold 200'
);
const rBorderStale = evaluatePhotoCacheReadiness(
  { ...batch7[4], borderId: 'film-rail' },
  {
    croppedOriginalKey: '',
    hasPreview: true,
    previewKey: exp.renderKey,
    croppedPreviewKey: '',
    hasTonedFull: true,
    tonedFullKey: exp.tonedFullKey,
    croppedTonedKey: '',
    hasFramed: true,
    framedKey: exp.framedKey
  },
  expNewBorder
);
assert.equal(rBorderStale.previewReady, true);
assert.equal(rBorderStale.toneReady, true);
assert.equal(rBorderStale.framedReady, false);

// Changing film invalidates previewReady, toneReady, and framedReady
const expNewFilm = computeExpectedCacheKeys(
  { ...batch7[4], film: 'kodak_portra_400' },
  '12,-8,0',
  'Kodak Portra 400'
);
const rFilmStale = evaluatePhotoCacheReadiness(
  { ...batch7[4], film: 'kodak_portra_400' },
  {
    croppedOriginalKey: '',
    hasPreview: true,
    previewKey: exp.renderKey,
    croppedPreviewKey: '',
    hasTonedFull: true,
    tonedFullKey: exp.tonedFullKey,
    croppedTonedKey: '',
    hasFramed: true,
    framedKey: exp.framedKey
  },
  expNewFilm
);
assert.equal(rFilmStale.previewReady, false);
assert.equal(rFilmStale.toneReady, false);
assert.equal(rFilmStale.framedReady, false);

// planPrecomputeCandidates: active=2, forward momentum (1 -> 2), window=[3, 4, 1]
// b1 (index 1, recently viewed) is fully ready -> skipped
// b3 (index 3, +1) is decoded but preview not ready -> stage 'render'
// b4 (index 4, +2) is undecoded -> stage 'decode'
const readinessMap = new Map([
  ['b1', rFull],
  ['b3', rDecodedOnly]
]);
const planFwd = planPrecomputeCandidates(batch7, 2, 1, readinessMap, new Set(), 3);
assert.deepEqual(planFwd, [
  { index: 3, id: 'b3', stage: 'render' },
  { index: 4, id: 'b4', stage: 'decode' }
]);

// When b3 advances to previewReady (needs tone/border) & b4 is in-flight decode, b3 moves to postprocess and b1 still skipped
readinessMap.set('b3', rPreviewOnly);
const planStage3 = planPrecomputeCandidates(batch7, 2, 1, readinessMap, new Set(['b4']), 3);
assert.deepEqual(planStage3, [
  { index: 3, id: 'b3', stage: 'postprocess' }
]);

// Reverse momentum (3 -> 2, dir=-1), window=[1, 0, 3]; b1 fully ready (skipped), b0 undecoded (decode), b3 postprocess
const planRev = planPrecomputeCandidates(batch7, 2, -1, readinessMap, new Set(), 3);
assert.deepEqual(planRev, [
  { index: 0, id: 'b0', stage: 'decode' },
  { index: 3, id: 'b3', stage: 'postprocess' }
]);

// 12. Full 20-photo batch precompute scheduling & compacted cache layer rules
const batch20 = Array.from({ length: 20 }, (_, i) =>
  createBatchPhoto(`p${i + 1}`, `file://p${i + 1}.jpg`, `IMG_${i + 1}.JPG`, DEFAULT_PAPER, 'kodak_portra_400', DEFAULT_PAPER)
);

// Standing on photo 01 (index 0): default window covers all remaining 19 photos (02..20) in order, never stopping at 04
const fullFrom0 = directionalNeighborIndices(20, 0, 0);
assert.equal(fullFrom0.length, 19);
assert.deepEqual(fullFrom0, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19]);

// Standing on photo 06 (index 5) with forward momentum: +1,+2,-1 first, then sweeps forward to end before backfilling (no zig-zag)
const fullFwd5 = directionalNeighborIndices(20, 5, 1);
assert.equal(fullFwd5.length, 19);
assert.deepEqual(fullFwd5, [6, 7, 4, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 3, 2, 1, 0]);

// Standing on photo 13 (index 12) with reverse momentum: -1,-2,+1 first, then sweeps backward to start before backfilling
const fullRev12 = directionalNeighborIndices(20, 12, -1);
assert.equal(fullRev12.length, 19);
assert.deepEqual(fullRev12, [11, 10, 13, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0, 14, 15, 16, 17, 18, 19]);

// Gaze-first (editor filmstrip scrolled ahead to [10..15] while standing on 01): protect +1 then compute visible strip first
const gazeScrolledFrom0 = directionalNeighborIndices(20, 0, 0, 19, undefined, {
  mode: 'editor',
  visibleRange: { start: 10, end: 15 }
});
assert.deepEqual(gazeScrolledFrom0.slice(0, 7), [1, 10, 11, 12, 13, 14, 15]);
assert.equal(gazeScrolledFrom0.length, 19);

// Gaze-first (forward jump to 06, filmstrip scrolled far right to [12..16]): protect +1 and -1, then compute visible strip [12..16]
const gazeScrolledFwd5 = directionalNeighborIndices(20, 5, 1, 19, undefined, {
  mode: 'editor',
  visibleRange: { start: 12, end: 16 }
});
assert.deepEqual(gazeScrolledFwd5, [6, 4, 12, 13, 14, 15, 16, 7, 8, 9, 10, 11, 17, 18, 19, 3, 2, 1, 0]);

// Gaze-first (active 06 inside visible [3..8], forward): +1,+2,-1, finish visible strip (8, 3), then smooth forward sweep 9..19 then 2,1,0
const gazeCenteredFwd5 = directionalNeighborIndices(20, 5, 1, 19, undefined, {
  mode: 'editor',
  visibleRange: { start: 3, end: 8 }
});
assert.deepEqual(gazeCenteredFwd5, [6, 7, 4, 8, 3, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 2, 1, 0]);

// Overview reading order (top visible grid [0..8], active=4): strict left-to-right top-to-bottom reading order
const overviewTop = directionalNeighborIndices(20, 4, 1, 19, undefined, {
  mode: 'overview',
  visibleRange: { start: 0, end: 8 }
});
assert.deepEqual(overviewTop, [0, 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19]);

// Overview reading order (scrolled to middle [9..17], active=4): visible grid first, then below, then above
const overviewScrolled = directionalNeighborIndices(20, 4, 1, 19, undefined, {
  mode: 'overview',
  visibleRange: { start: 9, end: 17 }
});
assert.deepEqual(overviewScrolled, [9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 8, 7, 6, 5, 3, 2, 1, 0]);

// planPrecomputeCandidates honors overview reading order context
const planOverview = planPrecomputeCandidates(batch20, 4, 1, new Map(), new Set(), 19, {
  mode: 'overview',
  visibleRange: { start: 6, end: 11 }
});
assert.deepEqual(planOverview.slice(0, 6).map((c) => c.id), ['p7', 'p8', 'p9', 'p10', 'p11', 'p12']);

// planPrecomputeCandidates with default window plans all 19 uncached photos
const plan20 = planPrecomputeCandidates(batch20, 0, 0, new Map(), new Set());
assert.equal(plan20.length, 19);
assert.equal(plan20[0].id, 'p2');
assert.equal(plan20[4].id, 'p6');
assert.equal(plan20[18].id, 'p20');

// Low-RAM mode: only 1 hot compacted neighbor + 1 in-progress item stay in RAM while remaining 18 spill to disk
const lowRamLru = new LruCacheIndex(BATCH_STAGE_CACHE_MAX_ITEMS, BATCH_STAGE_CACHE_MAX_BYTES);
const compactedBytes = estimatePixelMapBytes(1600, 1200); // 7.68 MB
lowRamLru.touch('p2', compactedBytes);
lowRamLru.touch('p3', compactedBytes);
assert.equal(lowRamLru.size(), 2);
assert.ok(lowRamLru.totalBytes() <= BATCH_STAGE_CACHE_MAX_BYTES);
assert.deepEqual(lowRamLru.evictableIdsWithPins(new Set(['p1', 'p2'])), []);
lowRamLru.touch('p4', compactedBytes);
assert.deepEqual(lowRamLru.evictableIdsWithPins(new Set(['p1', 'p2'])), ['p3']);

// resolveFinalCacheLayer across all 7 combinations
const basePhoto = createBatchPhoto('c1', 'file://c1.jpg', 'C1.JPG', DEFAULT_PAPER);
assert.equal(resolveFinalCacheLayer(computeExpectedCacheKeys(basePhoto, '', 'Portra 400')), 'original');
const croppedOrigPhoto = { ...basePhoto, geometry: { angle: 90, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1 } };
assert.equal(resolveFinalCacheLayer(computeExpectedCacheKeys(croppedOrigPhoto, '', 'Portra 400')), 'croppedOriginal');
const filmOnlyPhoto = { ...basePhoto, film: 'kodak_portra_400', paper: DEFAULT_PAPER };
assert.equal(resolveFinalCacheLayer(computeExpectedCacheKeys(filmOnlyPhoto, '', 'Portra 400')), 'preview');
const filmCroppedPhoto = { ...filmOnlyPhoto, geometry: { angle: 90, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1 } };
assert.equal(resolveFinalCacheLayer(computeExpectedCacheKeys(filmCroppedPhoto, '', 'Portra 400')), 'croppedPreview');
const filmTonedPhoto = { ...filmOnlyPhoto, tone: [15, 0, 0] };
assert.equal(resolveFinalCacheLayer(computeExpectedCacheKeys(filmTonedPhoto, '15,0,0', 'Portra 400')), 'tonedFull');
const filmTonedCroppedPhoto = { ...filmCroppedPhoto, tone: [15, 0, 0] };
assert.equal(resolveFinalCacheLayer(computeExpectedCacheKeys(filmTonedCroppedPhoto, '15,0,0', 'Portra 400')), 'croppedToned');
const framedPhoto = { ...filmTonedCroppedPhoto, borderId: 'studio-wide' };
assert.equal(resolveFinalCacheLayer(computeExpectedCacheKeys(framedPhoto, '15,0,0', 'Portra 400')), 'framed');

// Compacted framed snapshot (only framed PixelMap kept, input & all intermediate layers released) is fully ready
const expFramed = computeExpectedCacheKeys(framedPhoto, '15,0,0', 'Portra 400');
const compactedFramedSnap = {
  hasInput: false,
  hasOriginal: false,
  croppedOriginalKey: '',
  hasPreview: false,
  previewKey: '',
  croppedPreviewKey: '',
  hasTonedFull: false,
  tonedFullKey: '',
  croppedTonedKey: '',
  hasFramed: true,
  framedKey: expFramed.framedKey
};
assert.equal(isFinalLayerReady(framedPhoto, compactedFramedSnap, expFramed), true);
assert.equal(isSnapshotCompacted(compactedFramedSnap, expFramed), true);
assert.equal(isPhotoFullyPrecomputed(evaluatePhotoCacheReadiness(framedPhoto, compactedFramedSnap, expFramed)), true);

// Changing border on a compacted framed entry (no input/original/preview) triggers re-decode cleanly
const expDiffBorder = computeExpectedCacheKeys({ ...framedPhoto, borderId: 'film-rail' }, '15,0,0', 'Portra 400');
const rCompactedBorderStale = evaluatePhotoCacheReadiness(
  { ...framedPhoto, borderId: 'film-rail' },
  compactedFramedSnap,
  expDiffBorder
);
assert.equal(rCompactedBorderStale.decoded, false);

// Compacted film-only preview: adding tone or border skips decode & render and goes straight to postprocess
const expFilmOnly = computeExpectedCacheKeys(filmOnlyPhoto, '', 'Portra 400');
const compactedPreviewSnap = {
  hasInput: false,
  hasOriginal: false,
  croppedOriginalKey: '',
  hasPreview: true,
  previewKey: expFilmOnly.renderKey,
  croppedPreviewKey: '',
  hasTonedFull: false,
  tonedFullKey: '',
  croppedTonedKey: '',
  hasFramed: false,
  framedKey: ''
};
assert.equal(isSnapshotCompacted(compactedPreviewSnap, expFilmOnly), true);
const expFilmPlusTone = computeExpectedCacheKeys(filmTonedPhoto, '15,0,0', 'Portra 400');
const rPreviewAddTone = evaluatePhotoCacheReadiness(filmTonedPhoto, compactedPreviewSnap, expFilmPlusTone);
assert.equal(rPreviewAddTone.decoded, true);
assert.equal(rPreviewAddTone.previewReady, true);
assert.equal(rPreviewAddTone.toneReady, false);

// Compacted tonedFull: adding border skips decode, render, and tone -> straight to postprocess
const compactedTonedSnap = {
  hasInput: false,
  hasOriginal: false,
  croppedOriginalKey: '',
  hasPreview: false,
  previewKey: '',
  croppedPreviewKey: '',
  hasTonedFull: true,
  tonedFullKey: expFilmPlusTone.tonedFullKey,
  croppedTonedKey: '',
  hasFramed: false,
  framedKey: ''
};
const expTonedPlusBorder = computeExpectedCacheKeys(
  { ...filmTonedPhoto, borderId: 'studio-wide' },
  '15,0,0',
  'Portra 400'
);
const rTonedAddBorder = evaluatePhotoCacheReadiness(
  { ...filmTonedPhoto, borderId: 'studio-wide' },
  compactedTonedSnap,
  expTonedPlusBorder
);
assert.equal(rTonedAddBorder.decoded, true);
assert.equal(rTonedAddBorder.previewReady, true);
assert.equal(rTonedAddBorder.toneReady, true);
assert.equal(rTonedAddBorder.framedReady, false);

// Compacted preview when film changes (no input/original) requires re-decode
const expChangedFilm = computeExpectedCacheKeys(
  { ...filmOnlyPhoto, film: 'kodak_gold_200' },
  '',
  'Kodak Gold 200'
);
const rCompactedFilmStale = evaluatePhotoCacheReadiness(
  { ...filmOnlyPhoto, film: 'kodak_gold_200' },
  compactedPreviewSnap,
  expChangedFilm
);
assert.equal(rCompactedFilmStale.decoded, false);

// Compacted unedited JPG (original kept, input dropped): picking film can recover input from original -> stage render directly
const compactedOrigSnap = {
  hasInput: false,
  hasOriginal: true,
  croppedOriginalKey: '',
  hasPreview: false,
  previewKey: '',
  croppedPreviewKey: '',
  hasTonedFull: false,
  tonedFullKey: '',
  croppedTonedKey: '',
  hasFramed: false,
  framedKey: ''
};
const rJpgOrigToFilm = evaluatePhotoCacheReadiness(filmOnlyPhoto, compactedOrigSnap, expFilmOnly);
assert.equal(rJpgOrigToFilm.decoded, true);
assert.equal(rJpgOrigToFilm.previewReady, false);

// Compacted unedited RAW (original kept, linear input dropped): picking film requires re-decode to get linear input
const rawFilmPhoto = { ...filmOnlyPhoto, linear: true };
const rRawOrigToFilm = evaluatePhotoCacheReadiness(rawFilmPhoto, compactedOrigSnap, expFilmOnly);
assert.equal(rRawOrigToFilm.decoded, false);

// Verify serial precompute plans re-decode for RAW photo invalidated from original -> film (no deadlock)
const rawBatch = [
  { ...createBatchPhoto('r1', 'file://r1.dng', 'R1.DNG', DEFAULT_PAPER), linear: true, film: 'kodak_gold_200', paper: DEFAULT_PAPER },
  { ...createBatchPhoto('r2', 'file://r2.dng', 'R2.DNG', DEFAULT_PAPER), linear: true, film: 'kodak_gold_200', paper: DEFAULT_PAPER },
  { ...createBatchPhoto('r3', 'file://r3.dng', 'R3.DNG', DEFAULT_PAPER), linear: true, film: 'kodak_gold_200', paper: DEFAULT_PAPER }
];
const rawReadiness = new Map();
rawReadiness.set('r1', { decoded: true, geometryReady: true, previewReady: true, toneReady: true, framedReady: true });
rawReadiness.set('r2', evaluatePhotoCacheReadiness(rawBatch[1], compactedOrigSnap, computeExpectedCacheKeys(rawBatch[1], '', 'Kodak Gold 200')));
const rawPlan = planPrecomputeCandidates(rawBatch, 0, 0, rawReadiness, new Set());
assert.equal(rawPlan.length, 2);
assert.equal(rawPlan[0].id, 'r2');
assert.equal(rawPlan[0].stage, 'decode');
assert.equal(rawPlan[1].id, 'r3');
assert.equal(rawPlan[1].stage, 'decode');

// 16. Disk-restored JPEG originals satisfy display-only hits, but force source re-decode before any edit/precompute
const diskOrigItem = createBatchPhoto('d1', 'file://d1.png', 'D1.PNG', DEFAULT_PAPER);
const diskOrigSnap = {
  hasInput: false,
  hasOriginal: true,
  originalFromDisk: true,
  croppedOriginalKey: '',
  hasPreview: false,
  previewKey: '',
  croppedPreviewKey: '',
  hasTonedFull: false,
  tonedFullKey: '',
  croppedTonedKey: '',
  hasFramed: false,
  framedKey: ''
};
const diskUnmodifiedExpected = computeExpectedCacheKeys(diskOrigItem, '', '');
assert.equal(isFinalLayerReady(diskOrigItem, diskOrigSnap, diskUnmodifiedExpected), true);
assert.equal(evaluatePhotoCacheReadiness(diskOrigItem, diskOrigSnap, diskUnmodifiedExpected).decoded, true);

const diskFilmItem = { ...diskOrigItem, film: 'kodak_gold_200', paper: DEFAULT_PAPER };
const diskFilmExpected = computeExpectedCacheKeys(diskFilmItem, '', 'Kodak Gold 200');
assert.equal(evaluatePhotoCacheReadiness(diskFilmItem, diskOrigSnap, diskFilmExpected).decoded, false);

const diskToneItem = { ...diskOrigItem, tone: [10, 0, 0] };
const diskToneExpected = computeExpectedCacheKeys(diskToneItem, '10,0,0', '');
assert.equal(evaluatePhotoCacheReadiness(diskToneItem, diskOrigSnap, diskToneExpected).decoded, false);

const diskBorderItem = { ...diskOrigItem, borderId: 'polaroid_classic' };
const diskBorderExpected = computeExpectedCacheKeys(diskBorderItem, '', '');
assert.equal(evaluatePhotoCacheReadiness(diskBorderItem, diskOrigSnap, diskBorderExpected).decoded, false);

console.log('PASS: batch limits, delta sync, selective sync, live-sync exposure guard, cache LRU, directional prediction, full-batch precompute & compacted cache rules');
