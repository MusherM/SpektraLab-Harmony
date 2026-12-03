import type { BorderFraming } from './BorderFraming';
import type { PhotoGeometry } from './PhotoGeometry';
import type { BatchPhotoState } from './BatchRules';

export const BATCH_STAGE_CACHE_MAX_ITEMS: number = 2;
export const BATCH_STAGE_CACHE_MAX_BYTES: number = 48 * 1024 * 1024;
export const BORDER_OVERLAY_CACHE_MAX_ITEMS: number = 4;
export const BATCH_PRELOAD_MAX_AHEAD: number = 19;
export const BATCH_HOT_PIN_WINDOW: number = 1;
export const BATCH_HOT_RAM_CACHE_COUNT: number = 1;
export const BATCH_PRECOMPUTE_MAX_UNCOMPACTED: number = 1;
export const BATCH_PRECOMPUTE_RAW_MAX_UNCOMPACTED: number = 1;
export const BATCH_PRECOMPUTE_PHOTO_DECODE_CONCURRENCY: number = 1;
export const BATCH_PRECOMPUTE_RAW_DECODE_CONCURRENCY: number = 1;
export const BATCH_PRECOMPUTE_RENDER_CONCURRENCY: number = 1;
export const BATCH_PRECOMPUTE_POSTPROCESS_CONCURRENCY: number = 1;

export type BrowseDirection = -1 | 0 | 1;
export type PrecomputeStage = 'decode' | 'render' | 'postprocess';
export type PrecomputeOrderMode = 'editor' | 'overview';
export type FinalCacheLayer =
  | 'original'
  | 'croppedOriginal'
  | 'preview'
  | 'croppedPreview'
  | 'tonedFull'
  | 'croppedToned'
  | 'framed';

export interface VisibleIndexRange {
  start: number;
  end: number;
}

export interface PrecomputeOrderContext {
  mode?: PrecomputeOrderMode;
  visibleRange?: VisibleIndexRange;
}

export interface ExpectedPhotoCacheKeys {
  geometryKey: string;
  renderKey: string;
  toneOnlyKey: string;
  tonedFullKey: string;
  framingKey: string;
  framedKey: string;
}

export interface CachedPhotoKeysSnapshot {
  hasInput?: boolean;
  hasOriginal?: boolean;
  originalFromDisk?: boolean;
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

export function resolveFinalCacheLayer(expected: ExpectedPhotoCacheKeys): FinalCacheLayer {
  if (expected.framedKey) return 'framed';
  const geomIsFull = expected.geometryKey === 'full';
  if (expected.tonedFullKey) return geomIsFull ? 'tonedFull' : 'croppedToned';
  if (expected.renderKey) return geomIsFull ? 'preview' : 'croppedPreview';
  return geomIsFull ? 'original' : 'croppedOriginal';
}

export function isFinalLayerReady(
  item: BatchPhotoState,
  snapshot: CachedPhotoKeysSnapshot,
  expected: ExpectedPhotoCacheKeys
): boolean {
  if (item.pendingCropRatio.length > 0) return false;
  const layer = resolveFinalCacheLayer(expected);
  switch (layer) {
    case 'framed':
      return snapshot.hasFramed && snapshot.framedKey === expected.framedKey;
    case 'croppedToned':
      return snapshot.croppedTonedKey === (expected.tonedFullKey + '|' + expected.geometryKey);
    case 'tonedFull':
      return snapshot.hasTonedFull && snapshot.tonedFullKey === expected.tonedFullKey;
    case 'croppedPreview':
      return snapshot.croppedPreviewKey === (expected.renderKey + '|' + expected.geometryKey);
    case 'preview':
      return snapshot.hasPreview && snapshot.previewKey === expected.renderKey;
    case 'croppedOriginal':
      return snapshot.croppedOriginalKey === expected.geometryKey;
    case 'original':
      return snapshot.hasOriginal !== false;
  }
}

export function isSnapshotCompacted(
  snapshot: CachedPhotoKeysSnapshot,
  expected: ExpectedPhotoCacheKeys
): boolean {
  if (snapshot.hasInput !== false) return false;
  const pixelMapCount =
    (snapshot.hasOriginal !== false ? 1 : 0) +
    (snapshot.croppedOriginalKey ? 1 : 0) +
    (snapshot.hasPreview ? 1 : 0) +
    (snapshot.croppedPreviewKey ? 1 : 0) +
    (snapshot.hasTonedFull ? 1 : 0) +
    (snapshot.croppedTonedKey ? 1 : 0) +
    (snapshot.hasFramed ? 1 : 0);
  if (pixelMapCount !== 1) return false;
  const layer = resolveFinalCacheLayer(expected);
  switch (layer) {
    case 'framed':
      return snapshot.hasFramed && snapshot.framedKey === expected.framedKey;
    case 'croppedToned':
      return snapshot.croppedTonedKey === (expected.tonedFullKey + '|' + expected.geometryKey);
    case 'tonedFull':
      return snapshot.hasTonedFull && snapshot.tonedFullKey === expected.tonedFullKey;
    case 'croppedPreview':
      return snapshot.croppedPreviewKey === (expected.renderKey + '|' + expected.geometryKey);
    case 'preview':
      return snapshot.hasPreview && snapshot.previewKey === expected.renderKey;
    case 'croppedOriginal':
      return snapshot.croppedOriginalKey === expected.geometryKey;
    case 'original':
      return snapshot.hasOriginal !== false;
  }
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
  if (isFinalLayerReady(item, snapshot, expected)) {
    return {
      decoded: true,
      geometryReady: true,
      previewReady: true,
      toneReady: true,
      framedReady: true
    };
  }
  const hasInput = snapshot.hasInput !== false;
  const hasOriginal = snapshot.hasOriginal !== false;
  const hasUsableOriginal = hasOriginal && snapshot.originalFromDisk !== true;
  const canRecoverJpgInput = !item.linear && item.rawRotation === 0 && hasUsableOriginal;
  const hasPendingCrop = item.pendingCropRatio.length > 0;
  const geomIsFull = expected.geometryKey === 'full';

  const toneAlreadySatisfied = expected.tonedFullKey.length > 0 &&
    snapshot.hasTonedFull && snapshot.tonedFullKey === expected.tonedFullKey;
  const previewBaseReady = !expected.renderKey ||
    toneAlreadySatisfied ||
    (snapshot.hasPreview && snapshot.previewKey === expected.renderKey);

  // If film rendering is required but neither input nor recoverable JPG original exists, re-decode first.
  if (!previewBaseReady && !hasInput && !canRecoverJpgInput) {
    return {
      decoded: false,
      geometryReady: false,
      previewReady: false,
      toneReady: false,
      framedReady: false
    };
  }

  // If no film render is needed and tone isn't already satisfied, postprocess needs original when no film preview exists.
  if (previewBaseReady && !expected.renderKey && !toneAlreadySatisfied && !hasUsableOriginal) {
    return {
      decoded: false,
      geometryReady: false,
      previewReady: false,
      toneReady: false,
      framedReady: false
    };
  }

  const toneBaseReady = !expected.tonedFullKey || toneAlreadySatisfied;
  const toneCropReady = !expected.tonedFullKey || geomIsFull ||
    snapshot.croppedTonedKey === (expected.tonedFullKey + '|' + expected.geometryKey);
  const previewCropReady = !expected.renderKey || expected.tonedFullKey.length > 0 || geomIsFull ||
    snapshot.croppedPreviewKey === (expected.renderKey + '|' + expected.geometryKey);
  const originalCropReady = expected.renderKey.length > 0 || expected.tonedFullKey.length > 0 || geomIsFull ||
    snapshot.croppedOriginalKey === expected.geometryKey;
  const geometryReady = !hasPendingCrop && originalCropReady && previewCropReady;
  const previewReady = previewBaseReady;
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
  return currentIndex > previousIndex ? 1 : -1;
}

function clampVisibleRange(range: VisibleIndexRange | undefined, length: number): VisibleIndexRange | undefined {
  if (!range || length <= 0) return undefined;
  const maxIdx = length - 1;
  const rawStart = Math.min(range.start, range.end);
  const rawEnd = Math.max(range.start, range.end);
  const start = Math.max(0, Math.min(maxIdx, Math.floor(rawStart)));
  const end = Math.max(start, Math.min(maxIdx, Math.floor(rawEnd)));
  return { start, end };
}

export function directionalNeighborIndices(
  length: number,
  activeIndex: number,
  direction: BrowseDirection,
  maxWindow: number = BATCH_PRELOAD_MAX_AHEAD,
  isSkippable?: (index: number) => boolean,
  context?: PrecomputeOrderContext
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

  const mode: PrecomputeOrderMode = context?.mode ?? 'editor';
  const visible = clampVisibleRange(context?.visibleRange, length);

  if (mode === 'overview') {
    // Overview contact sheet: follow natural left-to-right, top-to-bottom reading order in the visible grid first.
    const start = visible ? visible.start : 0;
    const end = visible ? visible.end : length - 1;
    for (let idx = start; idx <= end; idx++) {
      if (tryAdd(idx)) return result;
    }
    for (let idx = end + 1; idx < length; idx++) {
      if (tryAdd(idx)) return result;
    }
    for (let idx = start - 1; idx >= 0; idx--) {
      if (tryAdd(idx)) return result;
    }
    return result;
  }

  const isVisible = (idx: number): boolean => !!visible && idx >= visible.start && idx <= visible.end;

  // Tier 1: protect immediate adjacent swipe neighbors, keeping forward/reverse tilt (+1,+2 before -1).
  if (direction === 1) {
    if (tryAdd(activeIndex + 1)) return result;
    if (!visible || isVisible(activeIndex + 2)) {
      if (tryAdd(activeIndex + 2)) return result;
    }
    if (tryAdd(activeIndex - 1)) return result;
  } else if (direction === -1) {
    if (tryAdd(activeIndex - 1)) return result;
    if (!visible || isVisible(activeIndex - 2)) {
      if (tryAdd(activeIndex - 2)) return result;
    }
    if (tryAdd(activeIndex + 1)) return result;
  } else {
    if (tryAdd(activeIndex + 1)) return result;
    if (tryAdd(activeIndex - 1)) return result;
  }

  // Tier 2: prioritize thumbnails currently visible in the filmstrip viewport (gaze-first).
  if (visible) {
    if (direction === -1) {
      for (let idx = Math.min(visible.end, activeIndex - 1); idx >= visible.start; idx--) {
        if (tryAdd(idx)) return result;
      }
      for (let idx = Math.max(visible.start, activeIndex + 1); idx <= visible.end; idx++) {
        if (tryAdd(idx)) return result;
      }
    } else if (direction === 1) {
      for (let idx = Math.max(visible.start, activeIndex + 1); idx <= visible.end; idx++) {
        if (tryAdd(idx)) return result;
      }
      if (activeIndex >= visible.start && activeIndex <= visible.end) {
        for (let idx = Math.min(visible.end, activeIndex - 1); idx >= visible.start; idx--) {
          if (tryAdd(idx)) return result;
        }
      } else {
        for (let idx = visible.start; idx <= visible.end; idx++) {
          if (tryAdd(idx)) return result;
        }
      }
    } else {
      if (activeIndex >= visible.start && activeIndex <= visible.end) {
        for (let idx = activeIndex + 1; idx <= visible.end; idx++) {
          if (tryAdd(idx)) return result;
        }
        for (let idx = activeIndex - 1; idx >= visible.start; idx--) {
          if (tryAdd(idx)) return result;
        }
      } else {
        for (let idx = visible.start; idx <= visible.end; idx++) {
          if (tryAdd(idx)) return result;
        }
      }
    }
  }

  // Tier 3: smooth directional sweep through remaining off-screen photos (no left-right zig-zagging).
  if (direction === -1) {
    for (let idx = activeIndex - 1; idx >= 0; idx--) {
      if (tryAdd(idx)) return result;
    }
    for (let idx = activeIndex + 1; idx < length; idx++) {
      if (tryAdd(idx)) return result;
    }
    return result;
  }

  for (let idx = activeIndex + 1; idx < length; idx++) {
    if (tryAdd(idx)) return result;
  }
  for (let idx = activeIndex - 1; idx >= 0; idx--) {
    if (tryAdd(idx)) return result;
  }
  return result;
}

export function planPrecomputeCandidates(
  items: BatchPhotoState[],
  activeIndex: number,
  direction: BrowseDirection,
  readinessById: Map<string, PhotoCacheReadiness>,
  inFlightIds: Set<string>,
  windowSize: number = BATCH_PRELOAD_MAX_AHEAD,
  context?: PrecomputeOrderContext
): PrecomputeCandidate[] {
  const neighbors = directionalNeighborIndices(
    items.length,
    activeIndex,
    direction,
    windowSize,
    (index: number): boolean => items[index].failedLoad,
    context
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
