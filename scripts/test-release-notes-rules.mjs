import assert from 'node:assert/strict';
import { readFileSync, existsSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';

const rulesSource = readFileSync(new URL('../entry/src/main/ets/common/ReleaseNotesRules.ets', import.meta.url), 'utf8');
const {
  normalizeSeenVersionCode,
  normalizeCurrentVersionCode,
  shouldAutoShowReleaseNotes,
  nextSeenVersionCode,
  resolveStartupUpdateAction,
  canOpenUpdatePrompt,
  computeReleaseNotesLayout
} = await import('data:text/javascript;base64,' + Buffer.from(stripTypeScriptTypes(rulesSource)).toString('base64'));

// 1. Version code normalization
assert.equal(normalizeSeenVersionCode(0), 0);
assert.equal(normalizeSeenVersionCode(-5), 0);
assert.equal(normalizeSeenVersionCode(Number.NaN), 0);
assert.equal(normalizeSeenVersionCode(Number.POSITIVE_INFINITY), 0);
assert.equal(normalizeSeenVersionCode(15.9), 15);
assert.equal(normalizeCurrentVersionCode(0), 0);
assert.equal(normalizeCurrentVersionCode(-1), 0);
assert.equal(normalizeCurrentVersionCode(15), 15);

// 2. First launch after upgrading from 1.9 or earlier (no recorded versionCode -> 0)
assert.equal(shouldAutoShowReleaseNotes(15, 0, true), true);
assert.equal(shouldAutoShowReleaseNotes(15, Number.NaN, true), true);
assert.equal(shouldAutoShowReleaseNotes(15, -3, true), true);

// 3. Same version second launch -> do not auto show again
assert.equal(shouldAutoShowReleaseNotes(15, 15, true), false);

// 4. Downgrade or lower version -> do not auto show
assert.equal(shouldAutoShowReleaseNotes(14, 15, true), false);

// 5. Future upgrade to higher versionCode -> auto show once again
assert.equal(shouldAutoShowReleaseNotes(16, 15, true), true);

// 6. Guard against empty content or invalid current versionCode
assert.equal(shouldAutoShowReleaseNotes(15, 0, false), false);
assert.equal(shouldAutoShowReleaseNotes(0, 0, true), false);
assert.equal(shouldAutoShowReleaseNotes(-1, 0, true), false);
assert.equal(shouldAutoShowReleaseNotes(Number.NaN, 0, true), false);

// 7. Monotonic nextSeenVersionCode
assert.equal(nextSeenVersionCode(15, 0), 15);
assert.equal(nextSeenVersionCode(15, 15), 15);
assert.equal(nextSeenVersionCode(14, 15), 15);
assert.equal(nextSeenVersionCode(16, 15), 16);
assert.equal(nextSeenVersionCode(15, Number.NaN), 15);

// 8. Startup modal mutual exclusion & priority
// Release notes take priority over update check on first launch after upgrade
assert.equal(resolveStartupUpdateAction(true, false, false, false, false), 'releaseNotes');
// Once release notes attempted and closed, allow update check if not attempted yet
assert.equal(resolveStartupUpdateAction(true, true, false, false, false), 'checkUpdate');
// When release notes dialog is currently open, never trigger another modal
assert.equal(resolveStartupUpdateAction(true, false, false, false, true), 'none');
assert.equal(resolveStartupUpdateAction(false, true, false, false, true), 'none');
// When update prompt is currently open, never trigger another modal
assert.equal(resolveStartupUpdateAction(true, false, false, true, false), 'none');
// When no release notes needed and update check not attempted yet -> checkUpdate
assert.equal(resolveStartupUpdateAction(false, true, false, false, false), 'checkUpdate');
// When both already attempted -> none
assert.equal(resolveStartupUpdateAction(false, true, true, false, false), 'none');

// 9. UpdatePrompt guard against overlapping ReleaseNotesDialog
assert.equal(canOpenUpdatePrompt(false, true, false), false);
assert.equal(canOpenUpdatePrompt(false, false, true), false);
assert.equal(canOpenUpdatePrompt(false, false, false), true);
assert.equal(canOpenUpdatePrompt(true, false, false), true);
assert.equal(canOpenUpdatePrompt(true, false, true), false);

// 10. Responsive long-card dialog layout across phone portrait, landscape, foldable
const portrait = computeReleaseNotesLayout(412, 915, 44, 28);
assert.ok(portrait.dialogWidthVp >= 340 && portrait.dialogWidthVp <= 460);
assert.equal(portrait.compact, false);
assert.ok(portrait.maxDialogHeightVp <= 760);
assert.ok(portrait.scrollMaxHeightVp >= 300);
assert.ok(portrait.scrollMaxHeightVp < portrait.maxDialogHeightVp);

const landscape = computeReleaseNotesLayout(915, 412, 0, 20, 44, 44);
assert.equal(landscape.dialogWidthVp, 460);
assert.equal(landscape.compact, true);
assert.ok(landscape.maxDialogHeightVp <= 360);
assert.ok(landscape.scrollMaxHeightVp >= 140);

const foldable = computeReleaseNotesLayout(820, 920, 32, 24);
assert.equal(foldable.dialogWidthVp, 460);
assert.equal(foldable.compact, false);

const smallPhone = computeReleaseNotesLayout(320, 568, 24, 0);
assert.ok(smallPhone.dialogWidthVp >= 280);
assert.ok(smallPhone.scrollMaxHeightVp >= 140);

// 11. Verify ReleaseNotes data integrity and media file presence (if any media is bound)
const notesSource = readFileSync(new URL('../entry/src/main/ets/common/ReleaseNotes.ets', import.meta.url), 'utf8');
const { RELEASE_NOTES_DOC } = await import('data:text/javascript;base64,' +
  Buffer.from(stripTypeScriptTypes(notesSource)).toString('base64'));
assert.ok(RELEASE_NOTES_DOC && typeof RELEASE_NOTES_DOC === 'object');
assert.ok(typeof RELEASE_NOTES_DOC.title === 'string' && RELEASE_NOTES_DOC.title.length > 0);
assert.ok(typeof RELEASE_NOTES_DOC.confirmLabel === 'string' && RELEASE_NOTES_DOC.confirmLabel.length > 0);
assert.ok(Array.isArray(RELEASE_NOTES_DOC.sections) && RELEASE_NOTES_DOC.sections.length > 0);

const seenIds = new Set();
const mediaDir = new URL('../entry/src/main/resources/base/media/', import.meta.url);
function assertMediaExists(name) {
  const candidates = ['.png', '.jpg', '.jpeg', '.webp', '.svg'];
  const found = candidates.some((ext) => existsSync(new URL(name + ext, mediaDir)));
  assert.ok(found, `Missing media resource for release notes: ${name}`);
}

if (RELEASE_NOTES_DOC.coverImage) {
  assertMediaExists(RELEASE_NOTES_DOC.coverImage);
}
const appUpdatesSource = readFileSync(new URL('../entry/src/main/ets/pages/AppUpdates.ets', import.meta.url), 'utf8');
for (const section of RELEASE_NOTES_DOC.sections) {
  assert.ok(typeof section.id === 'string' && section.id.length > 0);
  assert.ok(!seenIds.has(section.id), `Duplicate release note section id: ${section.id}`);
  seenIds.add(section.id);
  assert.ok(typeof section.title === 'string' && section.title.length > 0);
  const hasBody = (typeof section.summary === 'string' && section.summary.length > 0) ||
    (Array.isArray(section.bullets) && section.bullets.length > 0);
  assert.ok(hasBody, `Release note section ${section.id} must have summary or bullets`);
  if (section.image) {
    assertMediaExists(section.image);
    assert.ok(appUpdatesSource.includes(`case '${section.image}':`),
      `Missing resolveReleaseNoteMedia case for ${section.image} in AppUpdates.ets`);
    assert.ok(section.imageRatio === undefined || (Number.isFinite(section.imageRatio) && section.imageRatio > 0));
  }
}

console.log('PASS: release notes auto-show rules, mutual exclusion, responsive layout and content integrity');
