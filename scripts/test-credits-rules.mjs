import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';

const rulesSource = readFileSync(new URL('../entry/src/main/ets/common/CreditsRules.ets', import.meta.url), 'utf8');
const {
  WORDMARK_HOLD_MS,
  WORDMARK_HAPTIC_HINT_MS,
  CREDITS_AUTO_EXIT_MS,
  CREDITS_REDUCED_AUTO_EXIT_MS,
  CREDITS_EXIT_TRANSITION_MS,
  CREDITS_HEARTBEAT_BPM,
  CREDITS_HEARTBEAT_PERIOD_MS,
  CREDITS_HEARTBEAT_S2_DELAY_MS,
  computeWordmarkHoldProgress,
  shouldTriggerWordmarkCredits,
  shouldPulseWordmarkHoldHint,
  isWordmarkTouchCancelled,
  computeNextHeartbeatDelayMs,
  buildCreditsTimeline,
  evaluateOpticalScene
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

// 2. Pure optical timeline cadence, manual-back exit (no auto-exit), and reduced-motion degradation
assert.equal(CREDITS_AUTO_EXIT_MS, 0);
assert.equal(CREDITS_REDUCED_AUTO_EXIT_MS, 0);
assert.ok(CREDITS_EXIT_TRANSITION_MS >= 400, 'exit transition should be calm and unhurried');
assert.equal(CREDITS_HEARTBEAT_BPM, 40);
assert.equal(CREDITS_HEARTBEAT_PERIOD_MS, 1500);
assert.equal(CREDITS_HEARTBEAT_S2_DELAY_MS, 280);
assert.equal(computeNextHeartbeatDelayMs(10000, 1, 10000), 1500);
assert.equal(computeNextHeartbeatDelayMs(10000, 1, 10018), 1482);
assert.equal(computeNextHeartbeatDelayMs(10000, 4, 15990), 10);
assert.equal(computeNextHeartbeatDelayMs(10000, 4, 16200), 0);

const full = buildCreditsTimeline(false);
assert.equal(full.skipPrism, false);
assert.equal(full.skipEclipseMotion, false);
assert.ok(full.prismStartMs < full.prismPeakMs && full.prismPeakMs < full.prismEndMs);
assert.ok(full.eclipseStartMs < full.eclipseShadowStartMs && full.eclipseShadowStartMs < full.eclipseLockMs);
assert.ok(full.eclipseLockMs < full.eclipseAscentStartMs && full.eclipseAscentStartMs < full.eclipseAscentEndMs);
assert.ok(full.brandRevealMs < full.developMusherMs && full.developMusherMs < full.developDonutMs && full.developDonutMs < full.developHeartMs);
assert.equal(full.autoExitMs, 0);
assert.ok(full.hapticEvents.some((ev) => ev.heavy && ev.delayMs === full.eclipseLockMs), 'eclipse lock should trigger heavy haptic');

const reduced = buildCreditsTimeline(true);
assert.equal(reduced.skipPrism, true);
assert.equal(reduced.skipEclipseMotion, true);
assert.equal(reduced.hapticEvents.length, 0);
assert.equal(reduced.autoExitMs, 0);
assert.ok(reduced.brandRevealMs < reduced.developMusherMs && reduced.developMusherMs < reduced.developDonutMs && reduced.developDonutMs < reduced.developHeartMs);

// 3. Deterministic optical scene evaluator across phases
const sPrismPeak = evaluateOpticalScene(960, false);
assert.ok(sPrismPeak.prismAlpha > 0.9, 'prism should bloom cleanly at peak');
assert.equal(sPrismPeak.eclipseBirth, 0, 'eclipse should not start before prism peak');

const sLock = evaluateOpticalScene(full.eclipseLockMs, false);
assert.equal(sLock.prismAlpha, 0, 'prism should have collapsed before eclipse lock');
assert.equal(sLock.eclipseBirth, 1);
assert.equal(sLock.eclipseShadow, 1);
assert.ok(sLock.diamondFlash > 0.9, 'diamond-ring glint should peak at eclipse lock');

const sRest = evaluateOpticalScene(7200, false);
assert.equal(sRest.eclipseAscent, 1, 'eclipse should settle into crest position');
assert.equal(sRest.diamondFlash, 0, 'diamond flash should subside cleanly');
assert.equal(sRest.ambientAlpha, 1);
assert.equal(sRest.motesAlpha, 1);

const sReduced = evaluateOpticalScene(600, true);
assert.equal(sReduced.prismAlpha, 0);
assert.equal(sReduced.eclipseAscent, 1);
assert.equal(sReduced.diamondFlash, 0);
assert.equal(sReduced.motesAlpha, 0);

// 4. Credits page static integrity (pure optical, manual back exit only, GPU-composited, safe-area frozen)
const creditsSource = readFileSync(new URL('../entry/src/main/ets/pages/Credits.ets', import.meta.url), 'utf8');
assert.ok(creditsSource.includes("Span('Spektra')") && creditsSource.includes("Span('Lab')"));
assert.ok(creditsSource.includes("Text('Developed By')") && creditsSource.includes("Text('Musher')"));
assert.ok(creditsSource.includes("Text('Powered By')") && creditsSource.includes("Text('Donut')"));
assert.ok(creditsSource.includes("Text('With')"));
assert.ok(!creditsSource.includes("Button('关闭'"), 'Credits.ets should not render a persistent grey close button');
assert.ok(!creditsSource.includes('stocks.json'), 'Pure optical Credits.ets should not load film stocks');
assert.ok(!creditsSource.includes('autoExitMs'), 'Credits.ets should not schedule auto-exit; exit via system back only');
assert.ok(!creditsSource.includes('onClick('), 'Credits.ets should not accidentally dismiss on tap');
assert.ok(creditsSource.includes('clearTimers()') && creditsSource.includes('onBackPress()'));
assert.ok(creditsSource.includes('onPageHide()') && creditsSource.includes('onPageShow()'), 'Credits.ets should stop heartbeat and haptics when page hides');
assert.ok(creditsSource.includes('runHeartbeatBeat()') && creditsSource.includes('pulseHeartbeat(true)') && creditsSource.includes('pulseHeartbeat(false)') && creditsSource.includes('clearHeartbeatTimers()'), 'Credits.ets should run phase-locked 40bpm S1/S2 heartbeat synced with haptics and clean up on exit');
assert.ok(!creditsSource.includes('displaySync'), 'Credits.ets should rely on GPU-composited animateTo instead of per-frame displaySync Canvas loops');
assert.ok(!creditsSource.includes('Canvas('), 'Credits.ets should avoid full-screen Canvas redraws that saturate DDGR path triangulation');
assert.ok(!creditsSource.includes('.blur('), 'Credits.ets should avoid animated dynamic blur passes during optical reveal');
assert.ok(creditsSource.includes("AppStorage.setOrCreate('creditsImmersive', true)"), 'Credits.ets should freeze safe-area insets during immersive display to prevent home page shrink on exit');
assert.ok(creditsSource.includes("id('credits-prism')") && creditsSource.includes("id('credits-eclipse')"));
assert.ok(creditsSource.includes('isAnimationReduceEnabledSync'));
assert.ok(!creditsSource.includes('ANIMATOR_DURATION_SCALE'), 'Credits.ets should avoid querying unsupported global ANIMATOR_DURATION_SCALE');

const abilitySource = readFileSync(new URL('../entry/src/main/ets/entryability/EntryAbility.ets', import.meta.url), 'utf8');
assert.ok(abilitySource.includes("AppStorage.get<boolean>('creditsImmersive')"), 'EntryAbility.ets should guard safeInsets updates while creditsImmersive is active');
assert.ok(abilitySource.includes('REFRESH_DARKROOM_WINDOW_METRICS') && abilitySource.includes('onWindowStageDestroy'), 'EntryAbility.ets should subscribe to and clean up window metrics refresh events');
assert.ok(creditsSource.includes('REFRESH_DARKROOM_WINDOW_METRICS') && creditsSource.includes('creditsImmersiveSession'), 'Credits.ets should refresh darkroom window metrics on unfreeze with session guard');

// 5. Top wordmark trigger hook & motionless transition in Index.ets
const indexSource = readFileSync(new URL('../entry/src/main/ets/pages/Index.ets', import.meta.url), 'utf8');
assert.ok(indexSource.includes("id('top-wordmark')"), 'Index.ets should expose top-wordmark id');
assert.ok(indexSource.includes("pushUrl({ url: 'pages/Credits' })"), 'Index.ets should route to pages/Credits on wordmark hold');
assert.ok(indexSource.includes('this.cancelWordmarkHold()'), 'Index.ets should clean up wordmark hold timer on leave/release');
assert.ok(indexSource.includes('this.creditsTransition'), 'Index.ets should keep home page motionless during Credits push/pop');

console.log('PASS: pure optical credits rules, manual back exit, GPU layers and safe-area freeze integrity');
