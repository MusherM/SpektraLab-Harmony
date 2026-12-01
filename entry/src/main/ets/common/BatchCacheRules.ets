import type { BorderFraming } from './BorderFraming';
import type { PhotoGeometry } from './PhotoGeometry';
import type { BatchPhotoState } from './BatchRules';

export const BATCH_STAGE_CACHE_MAX_ITEMS: number = 8;
export const BATCH_STAGE_CACHE_MAX_BYTES: number = 160 * 1024 * 1024;
export const BORDER_OVERLAY_CACHE_MAX_ITEMS: number = 6;
export const BATCH_PRELOAD_MAX_AHEAD: number = 3;
export const BATCH_PRECOMPUTE_PHOTO_DECODE_CONCURRENCY: number = 2;
export const BATCH_PRECOMPUTE_RAW_DECODE_CONCURRENCY: number = 1;
export const BATCH_PRECOMPUTE_RENDER_CONCURRENCY: number = 1;
export const BATCH_PRECOMPUTE_POSTPROCESS_CONCURRENCY: number = 2;

export type BrowseDirection = -1 | 0 | 1;
export type PrecomputeStage = 'decode' | 'render' | 'postprocess';

export interface ExpectedPhotoCacheKeys {
  geometryKey: string;
  renderKey: string;
  toneOnlyKey: string;
  tonedFullKey: string;
  framingKey: string;
  framedKey: string;
}

export interface CachedPhotoKeysSnapshot {
  croppedOriginalKey: string;
  hasPreview: boolean;
  previewKey: string;
  croppedPreviewKey: string;
  hasTonedFull: boolean;
  tonedFullKey: string;
  croppedTonedKey: string;
  hasFramed: boolean;
  framedKey: string;
}

export interface PhotoCacheReadiness {
  decoded: boolean;
  geometryReady: boolean;
  previewReady: boolean;
  toneReady: boolean;
  framedReady: boolean;
}

export interface PrecomputeCandidate {
  index: number;
  id: string;
  stage: PrecomputeStage;
}

export function estimatePixelMapBytes(width: number, height: number): number {
  if (width <= 0 || height <= 0) return 0;
  return width * height * 4;
}

export function geometryCacheKey(g: PhotoGeometry): string {
  const cropped = g.ratio.includes(':') || g.left > 0 || g.top > 0 || g.right < 1 || g.bottom < 1;
  if (g.angle === 0 && !cropped) return 'full';
  return g.angle + '|' + g.ratio + '|' +
    g.left.toFixed(6) + ',' + g.top.toFixed(6) + ',' + g.right.toFixed(6) + ',' + g.bottom.toFixed(6);
}

export function renderCacheKey(film: string, paper: string, values: number[]): string {
  if (!film || !paper) return '';
  const v0 = (values[0] ?? 0).toFixed(2);
  const v1 = (values[1] ?? 1).toFixed(2);
  const v2 = (values[2] ?? 1).toFixed(2);
  const v3 = (values[3] ?? 1).toFixed(2);
  return film + '|' + paper + '|' + v0 + ',' + v1 + ',' + v2 + ',' + v3;
}

export function tonedCacheKey(baseKey: string, toneKey: string): string {
  if (!toneKey) return '';
  return baseKey + '|' + toneKey;
}

export function framingCacheKey(borderId: string, angle: number, framings: Map<string, BorderFraming>): string {
  if (!borderId) return '';
  const framing = framings.get(borderId + ':' + angle);
  if (!framing) return 'default';
  return framing.angle + '|' + framing.ratio + '|' +
    framing.left.toFixed(6) + ',' + framing.top.toFixed(6) + ',' +
    framing.right.toFixed(6) + ',' + framing.bottom.toFixed(6) + '|' +
    framing.baseAspect.toFixed(6);
}

export function framedCacheKey(
  baseKey: string,
  geomKey: string,
  borderId: string,
  borderFilm: string,
  framingKey: string
): string {
  if (!borderId) return '';
  return baseKey + '|' + geomKey + '|' + borderId + '|' + borderFilm + '|' + framingKey;
}

export function computeExpectedCacheKeys(
  item: BatchPhotoState,
  toneOnlyKey: string,
  borderFilmName: string
): ExpectedPhotoCacheKeys {
  const geometryKey = geometryCacheKey(item.geometry);
  const hasMaterials = item.film.length > 0 && item.paper.length > 0;
  const renderKey = hasMaterials ? renderCacheKey(item.film, item.paper, item.values) : '';
  const baseKey = renderKey ? renderKey : 'orig';
  const tonedFullKey = tonedCacheKey(baseKey, toneOnlyKey);
  const frameBaseKey = tonedFullKey ? tonedFullKey : baseKey;
  const framingKey = framingCacheKey(item.borderId, item.geometry.angle, item.borderFramings);
  const framedKey = framedCacheKey(frameBaseKey, geometryKey, item.borderId, borderFilmName, framingKey);
  return {
    geometryKey,
    renderKey,
    toneOnlyKey,
    tonedFullKey,
    framingKey,
    framedKey
  };
}

export function evaluatePhotoCacheReadiness(
  item: BatchPhotoState,
  snapshot: CachedPhotoKeysSnapshot | undefined,
  expected: ExpectedPhotoCacheKeys
): PhotoCacheReadiness {
  if (!snapshot) {
    return {
      decoded: false,
      geometryReady: false,
      previewReady: false,
      toneReady: false,
      framedReady: false
    };
  }
  const hasPendingCrop = item.pendingCropRatio.length > 0;
  const geomIsFull = expected.geometryKey === 'full';
  const previewBaseReady = !expected.renderKey ||
    (snapshot.hasPreview && snapshot.previewKey === expected.renderKey);
  const previewCropReady = !expected.renderKey || geomIsFull ||
    snapshot.croppedPreviewKey === (expected.renderKey + '|' + expected.geometryKey);
  const geometryReady = !hasPendingCrop &&
    (geomIsFull || (snapshot.croppedOriginalKey === expected.geometryKey && previewCropReady));
  const previewReady = previewBaseReady;
  const toneBaseReady = !expected.tonedFullKey ||
    (snapshot.hasTonedFull && snapshot.tonedFullKey === expected.tonedFullKey);
  const toneCropReady = !expected.tonedFullKey || geomIsFull ||
    snapshot.croppedTonedKey === (expected.tonedFullKey + '|' + expected.geometryKey);
  const toneReady = previewBaseReady && toneBaseReady && toneCropReady && !hasPendingCrop;
  const framedReady = !expected.framedKey ||
    (previewBaseReady && toneBaseReady && !hasPendingCrop && snapshot.hasFramed && snapshot.framedKey === expected.framedKey);
  return {
    decoded: true,
    geometryReady,
    previewReady,
    toneReady,
    framedReady
  };
}

export function isPhotoFullyPrecomputed(readiness: PhotoCacheReadiness | undefined): boolean {
  return !!readiness && readiness.decoded && readiness.geometryReady &&
    readiness.previewReady && readiness.toneReady && readiness.framedReady;
}

export function resolveBrowseDirection(previousIndex: number, currentIndex: number): BrowseDirection {
  if (previousIndex < 0 || currentIndex < 0 || previousIndex === currentIndex) return 0;
  const delta = currentIndex - previousIndex;
  if (delta === 1) return 1;
  if (delta === -1) return -1;
  return 0;
}

export function directionalNeighborIndices(
  length: number,
  activeIndex: number,
  direction: BrowseDirection,
  maxWindow: number = BATCH_PRELOAD_MAX_AHEAD,
  isSkippable?: (index: number) => boolean
): number[] {
  const result: number[] = [];
  if (length <= 1 || activeIndex < 0 || activeIndex >= length || maxWindow <= 0) {
    return result;
  }
  const seen = new Set<number>();
  const tryAdd = (idx: number): boolean => {
    if (idx < 0 || idx >= length || idx === activeIndex || seen.has(idx)) return false;
    seen.add(idx);
    if (isSkippable && isSkippable(idx)) return false;
    result.push(idx);
    return result.length >= maxWindow;
  };

  if (direction === 1) {
    // Forward momentum (e.g. i -> i+1): prioritize +1, +2, then back-fill -1, then expand outward.
    if (tryAdd(activeIndex + 1)) return result;
    if (tryAdd(activeIndex + 2)) return result;
    if (tryAdd(activeIndex - 1)) return result;
    for (let delta = 3; delta < length && result.length < maxWindow; delta++) {
      if (tryAdd(activeIndex + delta)) break;
      if (tryAdd(activeIndex - (delta - 1))) break;
    }
    return result;
  }

  if (direction === -1) {
    // Reverse momentum (e.g. i -> i-1): prioritize -1, -2, then back-fill +1, then expand outward.
    if (tryAdd(activeIndex - 1)) return result;
    if (tryAdd(activeIndex - 2)) return result;
    if (tryAdd(activeIndex + 1)) return result;
    for (let delta = 3; delta < length && result.length < maxWindow; delta++) {
      if (tryAdd(activeIndex - delta)) break;
      if (tryAdd(activeIndex + (delta - 1))) break;
    }
    return result;
  }

  // Initial load or non-adjacent jump: default +1 -> -1 -> +2 -> -2 ...
  for (let delta = 1; delta < length && result.length < maxWindow; delta++) {
    if (tryAdd(activeIndex + delta)) break;
    if (tryAdd(activeIndex - delta)) break;
  }
  return result;
}

export function planPrecomputeCandidates(
  items: BatchPhotoState[],
  activeIndex: number,
  direction: BrowseDirection,
  readinessById: Map<string, PhotoCacheReadiness>,
  inFlightIds: Set<string>,
  windowSize: number = BATCH_PRELOAD_MAX_AHEAD
): PrecomputeCandidate[] {
  const neighbors = directionalNeighborIndices(
    items.length,
    activeIndex,
    direction,
    windowSize,
    (index: number): boolean => items[index].failedLoad
  );
  const candidates: PrecomputeCandidate[] = [];
  for (const idx of neighbors) {
    const item = items[idx];
    if (inFlightIds.has(item.id)) continue;
    const readiness = readinessById.get(item.id);
    if (!readiness || !readiness.decoded) {
      candidates.push({ index: idx, id: item.id, stage: 'decode' });
      continue;
    }
    if (!readiness.previewReady) {
      candidates.push({ index: idx, id: item.id, stage: 'render' });
      continue;
    }
    if (!readiness.geometryReady || !readiness.toneReady || !readiness.framedReady) {
      candidates.push({ index: idx, id: item.id, stage: 'postprocess' });
    }
  }
  return candidates;
}

export class LruCacheIndex {
  private readonly maxItems: number;
  private readonly maxBytes: number;
  private order: string[] = [];
  private readonly bytesById: Map<string, number> = new Map<string, number>();
  private bytesTotal: number = 0;

  constructor(maxItems: number, maxBytes: number) {
    this.maxItems = Math.max(1, maxItems);
    this.maxBytes = Math.max(1, maxBytes);
  }

  size(): number {
    return this.order.length;
  }

  totalBytes(): number {
    return this.bytesTotal;
  }

  has(id: string): boolean {
    return this.bytesById.has(id);
  }

  touch(id: string, bytes: number): void {
    const safeBytes = Math.max(0, bytes);
    const prev = this.bytesById.get(id);
    if (prev !== undefined) {
      this.bytesTotal -= prev;
      this.order = this.order.filter((key: string) => key !== id);
    }
    this.bytesById.set(id, safeBytes);
    this.bytesTotal += safeBytes;
    this.order.push(id);
  }

  updateBytes(id: string, bytes: number): void {
    const prev = this.bytesById.get(id);
    if (prev === undefined) return;
    const safeBytes = Math.max(0, bytes);
    this.bytesTotal += safeBytes - prev;
    this.bytesById.set(id, safeBytes);
  }

  remove(id: string): boolean {
    const prev = this.bytesById.get(id);
    if (prev === undefined) return false;
    this.bytesById.delete(id);
    this.bytesTotal -= prev;
    this.order = this.order.filter((key: string) => key !== id);
    return true;
  }

  clear(): void {
    this.order = [];
    this.bytesById.clear();
    this.bytesTotal = 0;
  }

  evictableIdsWithPins(pinnedIds: Set<string>, extraItems: number = 0, extraBytes: number = 0): string[] {
    const evicted: string[] = [];
    let count = this.order.length + Math.max(0, extraItems);
    let bytes = this.bytesTotal + Math.max(0, extraBytes);
    for (const id of this.order) {
      if (count <= this.maxItems && bytes <= this.maxBytes) break;
      if (pinnedIds.has(id)) continue;
      const entryBytes = this.bytesById.get(id) ?? 0;
      evicted.push(id);
      count--;
      bytes -= entryBytes;
    }
    return evicted;
  }

  evictableIds(pinnedId?: string): string[] {
    const pins = new Set<string>();
    if (pinnedId) pins.add(pinnedId);
    return this.evictableIdsWithPins(pins);
  }

  keysOldestFirst(): string[] {
    return this.order.slice();
  }
}

export function preloadCandidateIndices(
  items: BatchPhotoState[],
  activeIndex: number,
  cachedIds: Set<string>,
  inFlightIds: Set<string>,
  maxCount: number = BATCH_PRELOAD_MAX_AHEAD,
  direction: BrowseDirection = 0
): number[] {
  return directionalNeighborIndices(
    items.length,
    activeIndex,
    direction,
    maxCount,
    (index: number): boolean => {
      const item = items[index];
      return item.failedLoad || cachedIds.has(item.id) || inFlightIds.has(item.id);
    }
  );
}
