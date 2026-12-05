import assert from 'node:assert/strict';
import { loadCommonModules } from './helpers/host-ets.mjs';

// Model Preferences' in-memory writes and durable flush independently.
let disk = new Map();
let memory = new Map();
let failFlush = false;
let reviewCalls = 0;
const settings = {
  getSync: (key, fallback) => memory.get(key) ?? fallback,
  putSync: (key, value) => memory.set(key, value),
  flushSync() {
    if (failFlush) throw Error('storage unavailable');
    disk = new Map(memory);
  },
};
const ctx = {};
globalThis.AppStorage = new Map();
const common = loadCommonModules({
  '@kit.AbilityKit': { common: {}, bundleManager: {
    BundleFlag: { GET_BUNDLE_INFO_DEFAULT: 0 }, getBundleInfoForSelfSync: () => ({ versionCode: 42 })
  } },
  '@kit.ArkData': { preferences: { getPreferencesSync: () => settings } },
  '@kit.AppGalleryKit': { updateManager: {}, commentManager: {
    async showCommentDialog() {
      reviewCalls++;
      throw Object.assign(Error('already reviewed'), { code: 1021500007 });
    }
  } },
  '@kit.BasicServicesKit': { BusinessError: Error },
  './AppLog': { AppLog: { record() {}, failure() {} } },
});
const { AppUpdateService: updates } = await common('AppUpdateService');
assert.equal(updates.automaticAllowed(ctx), true);
updates.defer(ctx);
memory = new Map(disk);
assert.equal(updates.automaticAllowed(ctx), false);
assert.equal(updates.shouldAutoShowReleaseNotes(ctx, true), true);
failFlush = true;
assert.equal(updates.markReleaseNotesSeen(ctx), false);
failFlush = false;
assert.equal(updates.markReleaseNotesSeen(ctx), true);
memory = new Map(disk);
assert.equal(updates.shouldAutoShowReleaseNotes(ctx, true), false, 'successful retry must survive restart');

const { AppReviewService: reviews } = await common('AppReviewService');
reviews.recordExport(ctx);
memory = new Map(disk);
assert.equal(JSON.parse(memory.get('ratingProgress')).exportCount, 1);
await reviews.requestIfEligible(ctx);
assert.equal(reviewCalls, 0);
// Resume an eligible user from a previous launch.
memory.set('ratingProgress', JSON.stringify({
  ...JSON.parse(memory.get('ratingProgress')), exportCount: 3, multipleExportDays: true
}));
await reviews.requestIfEligible(ctx);
assert.equal(reviewCalls, 1);
memory = new Map(disk);
assert.equal(JSON.parse(memory.get('ratingProgress')).alreadyReviewed, true);
await reviews.requestIfEligible(ctx);
assert.equal(reviewCalls, 1);
for (const damaged of ['{', 'null', '{}']) {
  disk.set('ratingProgress', damaged);
  memory = new Map(disk);
  reviews.recordExport(ctx);
  memory = new Map(disk);
  const recovered = JSON.parse(memory.get('ratingProgress'));
  assert.equal(recovered.exportCount, 1, 'recording resumes after damaged preferences');
  assert.equal(recovered.multipleExportDays, false);
  await reviews.requestIfEligible(ctx);
  assert.equal(reviewCalls, 1);
}
disk.set('ratingProgress', '{"alreadyReviewed":true}');
memory = new Map(disk);
reviews.recordExport(ctx);
await reviews.requestIfEligible(ctx);
assert.equal(reviewCalls, 1);
console.log('PASS update snooze, release notes storage recovery and review lifecycle');
