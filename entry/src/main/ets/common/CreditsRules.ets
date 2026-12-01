export const WORDMARK_HOLD_MS: number = 1200;
export const WORDMARK_HAPTIC_HINT_MS: number = 320;
export const WORDMARK_MOVE_CANCEL_VP: number = 18;
export const CREDITS_AUTO_EXIT_MS: number = 9000;
export const CREDITS_REDUCED_AUTO_EXIT_MS: number = 5200;
export const FILM_STRIP_TILT_DEG: number = -8;

export interface CreditsFilmFrame {
  index: number;
  dxCode: string;
  filmName: string;
  isFocusFrame: boolean;
}

export interface CreditsTimeline {
  reducedMotion: boolean;
  skipFilmStrip: boolean;
  skipFlash: boolean;
  safelightStartMs: number;
  safelightPulseMs: number;
  stripStartMs: number;
  stripDurationMs: number;
  stripHapticDelaysMs: number[];
  apertureOpenMs: number;
  flashStartMs: number;
  flashPeakMs: number;
  developMusherMs: number;
  developDonutMs: number;
  developHeartMs: number;
  heartbeatStartMs: number;
  autoExitMs: number;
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

export function formatDxFrameCode(index: number): string {
  const safe = Number.isFinite(index) && index >= 0 ? Math.floor(index) : 0;
  const num = Math.floor(safe / 2) + 1;
  return safe % 2 === 0 ? String(num) : String(num) + 'A';
}

const FALLBACK_FILM_NAMES: string[] = [
  'Kodak Gold 200',
  'Kodak Portra 400',
  'CineStill 800T',
  'Kodak Ektar 100',
  'Kodak Tri-X 400',
  'Ilford HP5 Plus 400',
  'Fujifilm Provia 100F',
  'Fujifilm Velvia 100',
  'Kodak Portra 160',
  'Kodak Ultramax 400',
  'Ilford Delta 400',
  'Fujifilm Superia 400'
];

export function buildCreditsFilmFrames(filmNames: string[], maxFrames: number = 12): CreditsFilmFrame[] {
  const limit = Number.isFinite(maxFrames) && maxFrames >= 3 ? Math.floor(maxFrames) : 12;
  const cleaned: string[] = [];
  for (let i = 0; i < filmNames.length; i++) {
    const raw = filmNames[i];
    if (typeof raw !== 'string') continue;
    const trimmed = raw.trim();
    if (!trimmed || trimmed === '未选中') continue;
    if (!cleaned.includes(trimmed)) {
      cleaned.push(trimmed);
    }
  }
  const source = cleaned.length > 0 ? cleaned : FALLBACK_FILM_NAMES;
  const count = Math.min(limit, Math.max(source.length, 6));
  const focusIndex = count - 2;
  const frames: CreditsFilmFrame[] = [];
  for (let i = 0; i < count; i++) {
    frames.push({
      index: i,
      dxCode: formatDxFrameCode(i),
      filmName: source[i % source.length],
      isFocusFrame: i === focusIndex
    });
  }
  return frames;
}

export function buildCreditsTimeline(reducedMotion: boolean): CreditsTimeline {
  if (reducedMotion) {
    return {
      reducedMotion: true,
      skipFilmStrip: true,
      skipFlash: true,
      safelightStartMs: 0,
      safelightPulseMs: 0,
      stripStartMs: 0,
      stripDurationMs: 0,
      stripHapticDelaysMs: [],
      apertureOpenMs: 0,
      flashStartMs: 0,
      flashPeakMs: 0,
      developMusherMs: 200,
      developDonutMs: 950,
      developHeartMs: 1700,
      heartbeatStartMs: 0,
      autoExitMs: CREDITS_REDUCED_AUTO_EXIT_MS
    };
  }
  // 0–0.6s dim + safelight, 0.6–3.0s film strip transport, 3.0–3.8s aperture + flash, 3.8–6.5s develop, ~9s auto-exit
  return {
    reducedMotion: false,
    skipFilmStrip: false,
    skipFlash: false,
    safelightStartMs: 40,
    safelightPulseMs: 280,
    stripStartMs: 600,
    stripDurationMs: 2400,
    stripHapticDelaysMs: [760, 1020, 1300, 1600, 1930, 2290, 2680],
    apertureOpenMs: 3000,
    flashStartMs: 3360,
    flashPeakMs: 3520,
    developMusherMs: 3800,
    developDonutMs: 4700,
    developHeartMs: 5550,
    heartbeatStartMs: 6150,
    autoExitMs: CREDITS_AUTO_EXIT_MS
  };
}
