export const REFRESH_DARKROOM_WINDOW_METRICS: string = 'refreshDarkroomWindowMetrics';

export const WORDMARK_HOLD_MS: number = 1200;
export const WORDMARK_HAPTIC_HINT_MS: number = 320;
export const WORDMARK_MOVE_CANCEL_VP: number = 18;
export const CREDITS_AUTO_EXIT_MS: number = 0;
export const CREDITS_REDUCED_AUTO_EXIT_MS: number = 0;
export const CREDITS_EXIT_TRANSITION_MS: number = 420;
export const CREDITS_HEARTBEAT_BPM: number = 40;
export const CREDITS_HEARTBEAT_PERIOD_MS: number = Math.round(60000 / CREDITS_HEARTBEAT_BPM);
export const CREDITS_HEARTBEAT_S1_UP_MS: number = 110;
export const CREDITS_HEARTBEAT_S1_DOWN_MS: number = 145;
export const CREDITS_HEARTBEAT_S2_DELAY_MS: number = 280;
export const CREDITS_HEARTBEAT_S2_UP_MS: number = 95;
export const CREDITS_HEARTBEAT_S2_DOWN_MS: number = 260;

export interface CreditsHapticEvent {
  delayMs: number;
  heavy: boolean;
}

export interface CreditsTimeline {
  reducedMotion: boolean;
  skipPrism: boolean;
  skipEclipseMotion: boolean;
  prismStartMs: number;
  prismPeakMs: number;
  prismEndMs: number;
  eclipseStartMs: number;
  eclipseShadowStartMs: number;
  eclipseLockMs: number;
  eclipseAscentStartMs: number;
  eclipseAscentEndMs: number;
  brandRevealMs: number;
  developMusherMs: number;
  dividerRevealMs: number;
  developDonutMs: number;
  developHeartMs: number;
  heartbeatStartMs: number;
  autoExitMs: number;
  hapticEvents: CreditsHapticEvent[];
}

export interface OpticalSceneState {
  prismEnter: number;
  prismCollapse: number;
  prismAlpha: number;
  eclipseBirth: number;
  eclipseShadow: number;
  eclipseAscent: number;
  diamondFlash: number;
  ambientAlpha: number;
  motesAlpha: number;
  breath: number;
}

function clamp01(v: number): number {
  if (!Number.isFinite(v)) return 0;
  if (v <= 0) return 0;
  if (v >= 1) return 1;
  return v;
}

function invLerp(a: number, b: number, v: number): number {
  if (b <= a) return v >= b ? 1 : 0;
  return clamp01((v - a) / (b - a));
}

function easeOutCubic(t: number): number {
  const c = clamp01(t);
  return 1 - Math.pow(1 - c, 3);
}

function easeInOutCubic(t: number): number {
  const c = clamp01(t);
  return c < 0.5 ? 4 * c * c * c : 1 - Math.pow(-2 * c + 2, 3) / 2;
}

function easeOutQuart(t: number): number {
  const c = clamp01(t);
  return 1 - Math.pow(1 - c, 4);
}

function easeInOutQuart(t: number): number {
  const c = clamp01(t);
  return c < 0.5 ? 8 * c * c * c * c : 1 - Math.pow(-2 * c + 2, 4) / 2;
}

function easeOutExpo(t: number): number {
  const c = clamp01(t);
  return c === 1 ? 1 : 1 - Math.pow(2, -10 * c);
}

export function computeWordmarkHoldProgress(elapsedMs: number): number {
  if (!Number.isFinite(elapsedMs) || elapsedMs <= 0) return 0;
  if (elapsedMs >= WORDMARK_HOLD_MS) return 1;
  return elapsedMs / WORDMARK_HOLD_MS;
}

export function shouldTriggerWordmarkCredits(elapsedMs: number, cancelled: boolean): boolean {
  if (cancelled || !Number.isFinite(elapsedMs)) return false;
  return elapsedMs >= WORDMARK_HOLD_MS;
}

export function shouldPulseWordmarkHoldHint(elapsedMs: number, hintPulsed: boolean, cancelled: boolean): boolean {
  if (cancelled || hintPulsed || !Number.isFinite(elapsedMs)) return false;
  return elapsedMs >= WORDMARK_HAPTIC_HINT_MS && elapsedMs < WORDMARK_HOLD_MS;
}

export function isWordmarkTouchCancelled(deltaX: number, deltaY: number): boolean {
  if (!Number.isFinite(deltaX) || !Number.isFinite(deltaY)) return true;
  return Math.hypot(deltaX, deltaY) > WORDMARK_MOVE_CANCEL_VP;
}

export function computeNextHeartbeatDelayMs(originMs: number, nextCycleIndex: number, nowMs: number): number {
  if (!Number.isFinite(originMs) || !Number.isFinite(nextCycleIndex) || !Number.isFinite(nowMs)) {
    return CREDITS_HEARTBEAT_PERIOD_MS;
  }
  const safeIndex = Math.max(1, Math.floor(nextCycleIndex));
  const targetMs = originMs + safeIndex * CREDITS_HEARTBEAT_PERIOD_MS;
  return Math.max(0, Math.round(targetMs - nowMs));
}

export function buildCreditsTimeline(reducedMotion: boolean): CreditsTimeline {
  if (reducedMotion) {
    return {
      reducedMotion: true,
      skipPrism: true,
      skipEclipseMotion: true,
      prismStartMs: 0,
      prismPeakMs: 0,
      prismEndMs: 0,
      eclipseStartMs: 0,
      eclipseShadowStartMs: 0,
      eclipseLockMs: 0,
      eclipseAscentStartMs: 0,
      eclipseAscentEndMs: 0,
      brandRevealMs: 120,
      developMusherMs: 280,
      dividerRevealMs: 720,
      developDonutMs: 880,
      developHeartMs: 1480,
      heartbeatStartMs: 0,
      autoExitMs: CREDITS_REDUCED_AUTO_EXIT_MS,
      hapticEvents: []
    };
  }
  // Pure optical cadence:
  // 0.12–1.92s anamorphic spectrum prism refraction -> 1.40–2.98s halation eclipse + diamond-ring lock ->
  // 2.98–3.98s crest ascent -> 3.64–6.80s optical-focus credits -> ~9.0s serene auto-exit
  return {
    reducedMotion: false,
    skipPrism: false,
    skipEclipseMotion: false,
    prismStartMs: 120,
    prismPeakMs: 960,
    prismEndMs: 1920,
    eclipseStartMs: 1400,
    eclipseShadowStartMs: 1880,
    eclipseLockMs: 2680,
    eclipseAscentStartMs: 2980,
    eclipseAscentEndMs: 3980,
    brandRevealMs: 3640,
    developMusherMs: 4040,
    dividerRevealMs: 4640,
    developDonutMs: 4800,
    developHeartMs: 5540,
    heartbeatStartMs: 6240,
    autoExitMs: CREDITS_AUTO_EXIT_MS,
    hapticEvents: [
      { delayMs: 360, heavy: false },
      { delayMs: 2680, heavy: true },
      { delayMs: 4080, heavy: false },
      { delayMs: 4840, heavy: false },
      { delayMs: 5580, heavy: false }
    ]
  };
}

export function evaluateOpticalScene(elapsedMs: number, reducedMotion: boolean): OpticalSceneState {
  const safeMs = Number.isFinite(elapsedMs) && elapsedMs > 0 ? elapsedMs : 0;
  if (reducedMotion) {
    const fadeIn = easeOutCubic(invLerp(0, 520, safeMs));
    return {
      prismEnter: 0,
      prismCollapse: 1,
      prismAlpha: 0,
      eclipseBirth: fadeIn,
      eclipseShadow: 1,
      eclipseAscent: 1,
      diamondFlash: 0,
      ambientAlpha: fadeIn * 0.85,
      motesAlpha: 0,
      breath: 0.5
    };
  }

  const timeline = buildCreditsTimeline(false);
  const prismEnter = easeOutQuart(invLerp(timeline.prismStartMs, timeline.prismPeakMs, safeMs));
  const prismCollapse = easeInOutQuart(invLerp(1180, timeline.prismEndMs, safeMs));
  const prismAlpha = prismEnter * (1 - prismCollapse);

  const eclipseBirth = easeOutQuart(invLerp(timeline.eclipseStartMs, 2200, safeMs));
  const eclipseShadow = easeInOutCubic(invLerp(timeline.eclipseShadowStartMs, timeline.eclipseLockMs, safeMs));
  const eclipseAscent = easeInOutQuart(invLerp(timeline.eclipseAscentStartMs, timeline.eclipseAscentEndMs, safeMs));

  const glintUp = easeOutExpo(invLerp(timeline.eclipseLockMs - 200, timeline.eclipseLockMs, safeMs));
  const glintDown = 1 - easeOutCubic(invLerp(timeline.eclipseLockMs, timeline.eclipseLockMs + 560, safeMs));
  const diamondFlash = clamp01(glintUp * glintDown);

  const ambientAlpha = easeOutCubic(invLerp(2760, 4220, safeMs));
  const motesAlpha = easeOutCubic(invLerp(3160, 4460, safeMs));
  const breath = 0.5 + 0.5 * Math.sin((safeMs / 1000) * 1.45);

  return {
    prismEnter: prismEnter,
    prismCollapse: prismCollapse,
    prismAlpha: prismAlpha,
    eclipseBirth: eclipseBirth,
    eclipseShadow: eclipseShadow,
    eclipseAscent: eclipseAscent,
    diamondFlash: diamondFlash,
    ambientAlpha: ambientAlpha,
    motesAlpha: motesAlpha,
    breath: breath
  };
}
