import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';

const rulesSource = readFileSync(new URL('../entry/src/main/ets/common/CreditsRules.ets', import.meta.url), 'utf8');
const {
  WORDMARK_HOLD_MS,
  WORDMARK_HAPTIC_HINT_MS,
  CREDITS_AUTO_EXIT_MS,
  FILM_STRIP_TILT_DEG,
  computeWordmarkHoldProgress,
  shouldTriggerWordmarkCredits,
  shouldPulseWordmarkHoldHint,
  isWordmarkTouchCancelled,
  formatDxFrameCode,
  buildCreditsFilmFrames,
  buildCreditsTimeline
} = await import('data:text/javascript;base64,' + Buffer.from(stripTypeScriptTypes(rulesSource)).toString('base64'));

// 1. Wordmark 1.2s hold threshold, progress clamping, early release & movement cancellation
assert.equal(WORDMARK_HOLD_MS, 1200);
assert.equal(computeWordmarkHoldProgress(-10), 0);
assert.equal(computeWordmarkHoldProgress(0), 0);
assert.equal(computeWordmarkHoldProgress(600), 0.5);
assert.equal(computeWordmarkHoldProgress(1200), 1);
assert.equal(computeWordmarkHoldProgress(2400), 1);
assert.equal(shouldTriggerWordmarkCredits(1199, false), false);
assert.equal(shouldTriggerWordmarkCredits(1200, false), true);
assert.equal(shouldTriggerWordmarkCredits(1500, true), false);
assert.equal(shouldPulseWordmarkHoldHint(WORDMARK_HAPTIC_HINT_MS - 1, false, false), false);
assert.equal(shouldPulseWordmarkHoldHint(WORDMARK_HAPTIC_HINT_MS, false, false), true);
assert.equal(shouldPulseWordmarkHoldHint(WORDMARK_HAPTIC_HINT_MS + 100, true, false), false);
assert.equal(shouldPulseWordmarkHoldHint(WORDMARK_HAPTIC_HINT_MS + 100, false, true), false);
assert.equal(isWordmarkTouchCancelled(5, 5), false);
assert.equal(isWordmarkTouchCancelled(20, 0), true);
assert.equal(isWordmarkTouchCancelled(0, 20), true);

// 2. DX frame numbering sequence
assert.equal(formatDxFrameCode(0), '1');
assert.equal(formatDxFrameCode(1), '1A');
assert.equal(formatDxFrameCode(2), '2');
assert.equal(formatDxFrameCode(3), '2A');
assert.equal(formatDxFrameCode(10), '6');
assert.equal(formatDxFrameCode(11), '6A');

// 3. Film frames order preservation, filtering, and single focus frame
const frames = buildCreditsFilmFrames(['未选中', '', 'Kodak Gold 200', 'Kodak Portra 400', 'CineStill 800T', 'Kodak Gold 200'], 8);
assert.equal(frames.length, 6);
assert.equal(frames[0].filmName, 'Kodak Gold 200');
assert.equal(frames[1].filmName, 'Kodak Portra 400');
assert.equal(frames[2].filmName, 'CineStill 800T');
assert.equal(frames[0].dxCode, '1');
assert.equal(frames[1].dxCode, '1A');
assert.equal(frames.filter((f) => f.isFocusFrame).length, 1);

const fallbackFrames = buildCreditsFilmFrames([], 10);
assert.equal(fallbackFrames.length, 10);
assert.ok(fallbackFrames.every((f) => f.filmName.length > 0));

// 4. Full timeline cadence and reduced-motion degradation
assert.equal(FILM_STRIP_TILT_DEG, -8);
const full = buildCreditsTimeline(false);
assert.equal(full.skipFilmStrip, false);
assert.equal(full.skipFlash, false);
assert.equal(full.stripStartMs, 600);
assert.equal(full.stripStartMs + full.stripDurationMs, 3000);
assert.equal(full.apertureOpenMs, 3000);
assert.ok(full.flashStartMs > 3000 && full.flashStartMs < 3800);
assert.equal(full.developMusherMs, 3800);
assert.ok(full.developDonutMs > full.developMusherMs && full.developHeartMs > full.developDonutMs);
assert.equal(full.autoExitMs, CREDITS_AUTO_EXIT_MS);
assert.ok(full.stripHapticDelaysMs.length >= 5);

const reduced = buildCreditsTimeline(true);
assert.equal(reduced.skipFilmStrip, true);
assert.equal(reduced.skipFlash, true);
assert.equal(reduced.stripHapticDelaysMs.length, 0);
assert.ok(reduced.developMusherMs < reduced.developDonutMs && reduced.developDonutMs < reduced.developHeartMs);

// 5. Credits page static integrity (dismiss hooks, cleanup, and existing copy reuse)
const creditsSource = readFileSync(new URL('../entry/src/main/ets/pages/Credits.ets', import.meta.url), 'utf8');
assert.ok(creditsSource.includes("Text('Developed By')") && creditsSource.includes("Text('Musher')"));
assert.ok(creditsSource.includes("Text('Powered By')") && creditsSource.includes("Text('Donut')"));
assert.ok(creditsSource.includes("Button('关闭'"));
assert.ok(creditsSource.includes('clearTimers()') && creditsSource.includes('onBackPress()'));
assert.ok(creditsSource.includes('isAnimationReduceEnabledSync'));

// 6. Top wordmark trigger hook in Index.ets
const indexSource = readFileSync(new URL('../entry/src/main/ets/pages/Index.ets', import.meta.url), 'utf8');
assert.ok(indexSource.includes("id('top-wordmark')"), 'Index.ets should expose top-wordmark id');
assert.ok(indexSource.includes("pushUrl({ url: 'pages/Credits' })"), 'Index.ets should route to pages/Credits on wordmark hold');
assert.ok(indexSource.includes('this.cancelWordmarkHold()'), 'Index.ets should clean up wordmark hold timer on leave/release');

console.log('PASS: credits wordmark hold, DX film strip sequence, darkroom developing timeline and reduced-motion rules');
