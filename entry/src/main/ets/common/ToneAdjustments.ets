export const TONE_MIN: number = -100;
export const TONE_MAX: number = 100;
export const TONE_TEMPERATURE: number = 0;
export const TONE_CONTRAST: number = 1;
export const TONE_SATURATION: number = 2;
export const DEFAULT_TONE_VALUES: number[] = [0, 0, 0];

const LUMA_R: number = 0.2126;
const LUMA_G: number = 0.7152;
const LUMA_B: number = 0.0722;

export function normalizeToneValue(value: number): number {
  if (!Number.isFinite(value)) return 0;
  const rounded = Math.round(Math.max(TONE_MIN, Math.min(TONE_MAX, value)));
  return rounded === 0 ? 0 : rounded;
}

export function normalizeToneValues(values?: number[]): number[] {
  return [
    normalizeToneValue(values && values.length > 0 ? values[0] : 0),
    normalizeToneValue(values && values.length > 1 ? values[1] : 0),
    normalizeToneValue(values && values.length > 2 ? values[2] : 0)
  ];
}

export function hasToneAdjustments(tone: number[]): boolean {
  return normalizeToneValue(tone[0] ?? 0) !== 0 ||
    normalizeToneValue(tone[1] ?? 0) !== 0 ||
    normalizeToneValue(tone[2] ?? 0) !== 0;
}

export function toneValuesEqual(a: number[], b: number[]): boolean {
  return normalizeToneValue(a[0] ?? 0) === normalizeToneValue(b[0] ?? 0) &&
    normalizeToneValue(a[1] ?? 0) === normalizeToneValue(b[1] ?? 0) &&
    normalizeToneValue(a[2] ?? 0) === normalizeToneValue(b[2] ?? 0);
}

export function toneCacheKey(tone: number[]): string {
  const t0 = normalizeToneValue(tone[0] ?? 0);
  const t1 = normalizeToneValue(tone[1] ?? 0);
  const t2 = normalizeToneValue(tone[2] ?? 0);
  if (t0 === 0 && t1 === 0 && t2 === 0) return '';
  return t0 + ',' + t1 + ',' + t2;
}

export function formatToneValue(value: number): string {
  const v = normalizeToneValue(value);
  return v > 0 ? '+' + v : String(v);
}

// 4x5 RGBA color matrix in row-major order.
// Applies Temperature -> Contrast -> Saturation in sRGB [0, 1] space.
// offsetScale = 1 for normalized [0, 1] offset (ArkUI ColorFilter), or 255 for [0, 255] offset.
export function buildToneColorMatrix(
  temperature: number,
  contrast: number,
  saturation: number,
  offsetScale: number = 1
): number[] {
  const temp = normalizeToneValue(temperature);
  const cont = normalizeToneValue(contrast);
  const satVal = normalizeToneValue(saturation);
  if (temp === 0 && cont === 0 && satVal === 0) {
    return [
      1, 0, 0, 0, 0,
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0
    ];
  }

  // 1. Temperature (warm/cool channel balance with neutral luminance normalization)
  const t = temp / 100;
  const wR = 1 + 0.28 * t;
  const wG = 1 + 0.04 * t;
  const wB = 1 - 0.30 * t;
  const lumaScale = LUMA_R * wR + LUMA_G * wG + LUMA_B * wB;
  const rGain = wR / lumaScale;
  const gGain = wG / lumaScale;
  const bGain = wB / lumaScale;

  // 2. Contrast around mid-gray pivot 0.5
  const c = cont / 100;
  const cf = c >= 0 ? (1 + c * 0.80) : (1 + c * 0.65);
  const offset = 0.5 * (1 - cf) * offsetScale;

  // 3. Saturation around Rec.709 luminance (-100 => exact grayscale sat=0)
  const sat = 1 + satVal / 100;
  const inv = 1 - sat;

  const cr = cf * rGain;
  const cg = cf * gGain;
  const cb = cf * bGain;

  const m00 = (LUMA_R * inv + sat) * cr;
  const m01 = (LUMA_G * inv) * cg;
  const m02 = (LUMA_B * inv) * cb;

  const m10 = (LUMA_R * inv) * cr;
  const m11 = (LUMA_G * inv + sat) * cg;
  const m12 = (LUMA_B * inv) * cb;

  const m20 = (LUMA_R * inv) * cr;
  const m21 = (LUMA_G * inv) * cg;
  const m22 = (LUMA_B * inv + sat) * cb;

  return [
    m00, m01, m02, 0, offset,
    m10, m11, m12, 0, offset,
    m20, m21, m22, 0, offset,
    0, 0, 0, 1, 0
  ];
}

// Applies exact fixed-point (10-bit fractional precision) tone transform in-place on straight RGBA8888 pixels.
// Returns true when pixels were modified, false when all tone values are neutral (0, 0, 0).
export function applyToneToRgbaBuffer(
  buffer: ArrayBuffer,
  temperature: number,
  contrast: number,
  saturation: number
): boolean {
  const temp = normalizeToneValue(temperature);
  const cont = normalizeToneValue(contrast);
  const satVal = normalizeToneValue(saturation);
  if (temp === 0 && cont === 0 && satVal === 0) return false;

  const m = buildToneColorMatrix(temp, cont, satVal, 255);
  const k00 = Math.round(m[0] * 1024);
  const k01 = Math.round(m[1] * 1024);
  const k02 = Math.round(m[2] * 1024);
  const k04 = Math.round(m[4] * 1024) + 512;

  const k10 = Math.round(m[5] * 1024);
  const k11 = Math.round(m[6] * 1024);
  const k12 = Math.round(m[7] * 1024);
  const k14 = Math.round(m[9] * 1024) + 512;

  const k20 = Math.round(m[10] * 1024);
  const k21 = Math.round(m[11] * 1024);
  const k22 = Math.round(m[12] * 1024);
  const k24 = Math.round(m[14] * 1024) + 512;

  const rgba = new Uint8Array(buffer);
  const len = rgba.length;
  for (let i = 0; i < len; i += 4) {
    const r = rgba[i];
    const g = rgba[i + 1];
    const b = rgba[i + 2];
    const nr = (k00 * r + k01 * g + k02 * b + k04) >> 10;
    const ng = (k10 * r + k11 * g + k12 * b + k14) >> 10;
    const nb = (k20 * r + k21 * g + k22 * b + k24) >> 10;
    rgba[i] = nr < 0 ? 0 : (nr > 255 ? 255 : nr);
    rgba[i + 1] = ng < 0 ? 0 : (ng > 255 ? 255 : ng);
    rgba[i + 2] = nb < 0 ? 0 : (nb > 255 ? 255 : nb);
  }
  return true;
}
