import type { BorderFraming } from './BorderFraming';
import type { PhotoGeometry } from './PhotoGeometry';
import { DEFAULT_TONE_VALUES, hasToneAdjustments, normalizeToneValue } from './ToneAdjustments';

export const BATCH_MAX_PHOTOS: number = 20;
export const DEFAULT_BATCH_VALUES: number[] = [0, 1, 1, 1];

export interface Stock {
  id: string;
  name: string;
  paper: boolean;
  group: string;
  reversal: boolean;
  monochrome: boolean;
  targetPrint: string;
}

export interface SyncOptions {
  materials: boolean;
  tone: boolean;
  effects: boolean;
  exposure: boolean;
  border: boolean;
  cropRatio: boolean;
}

export function defaultSyncOptions(): SyncOptions {
  return {
    materials: true,
    tone: true,
    effects: true,
    exposure: false,
    border: true,
    cropRatio: false
  };
}

export interface BatchPhotoState {
  id: string;
  uri: string;
  name: string;
  linear: boolean;
  widthPx: number;
  heightPx: number;
  rawRotation: number;
  film: string;
  paper: string;
  lastColorPaper: string;
  values: number[];
  tone: number[];
  borderId: string;
  geometry: PhotoGeometry;
  pendingCropRatio: string;
  borderFramings: Map<string, BorderFraming>;
  dirty: boolean;
  exported: boolean;
  failedLoad: boolean;
  warning: string;
}

export interface MergeBatchResult {
  added: string[];
  duplicateCount: number;
  truncatedCount: number;
}

export interface BatchExportSummary {
  targetIndices: number[];
  exportableIndices: number[];
  skippedRawIndices: number[];
  skippedUneditedIndices: number[];
  skippedFailedIndices: number[];
}

export function isKnownPhotoFilename(name: string): boolean {
  return /\.(jpe?g|png|heic|heif|webp|gif|bmp|avif)$/i.test(name);
}

export function isKnownRawFilename(name: string): boolean {
  return /\.(dng|cr[23w]|nef|nrw|arw|srf|sr2|raf|rw2|orf|pef|ptx|3fr|fff|iiq|rwl|srw|x3f|mrw|mos|kdc|dcr|erf|mef|raw)$/i.test(name);
}

export function emptyPhotoGeometry(): PhotoGeometry {
  return { angle: 0, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1 };
}

export function clonePhotoGeometry(g: PhotoGeometry): PhotoGeometry {
  return {
    angle: g.angle,
    ratio: g.ratio,
    left: g.left,
    top: g.top,
    right: g.right,
    bottom: g.bottom
  };
}

export function geometryEquals(a: PhotoGeometry, b: PhotoGeometry): boolean {
  return a.angle === b.angle &&
    a.ratio === b.ratio &&
    Math.abs(a.left - b.left) < 1e-6 &&
    Math.abs(a.top - b.top) < 1e-6 &&
    Math.abs(a.right - b.right) < 1e-6 &&
    Math.abs(a.bottom - b.bottom) < 1e-6;
}

export function hasBatchMaterials(item: BatchPhotoState): boolean {
  return item.film.length > 0 && item.paper.length > 0;
}

export function hasBatchGeometry(item: BatchPhotoState): boolean {
  const g = item.geometry;
  return g.angle !== 0 || g.ratio.includes(':') || g.left > 0 || g.top > 0 || g.right < 1 || g.bottom < 1;
}

export function hasBatchTone(item: BatchPhotoState): boolean {
  return hasToneAdjustments(item.tone);
}

export function canExportBatchItem(item: BatchPhotoState): boolean {
  return item.uri.length > 0 && !item.failedLoad &&
    (hasBatchMaterials(item) || (!item.linear && (hasBatchGeometry(item) || item.borderId.length > 0 || hasBatchTone(item))));
}

export function createBatchPhoto(
  id: string,
  uri: string,
  name: string,
  defaultPaper: string,
  recipeFilm?: string,
  recipePaper?: string,
  recipeMonochrome?: boolean
): BatchPhotoState {
  const hasRecipe = !!recipeFilm && !!recipePaper;
  return {
    id,
    uri,
    name,
    linear: isKnownRawFilename(name),
    widthPx: 0,
    heightPx: 0,
    rawRotation: 0,
    film: hasRecipe ? recipeFilm! : '',
    paper: hasRecipe ? recipePaper! : '',
    lastColorPaper: hasRecipe && recipeMonochrome !== true ? recipePaper! : defaultPaper,
    values: DEFAULT_BATCH_VALUES.slice(),
    tone: DEFAULT_TONE_VALUES.slice(),
    borderId: '',
    geometry: emptyPhotoGeometry(),
    pendingCropRatio: '',
    borderFramings: new Map<string, BorderFraming>(),
    dirty: hasRecipe,
    exported: false,
    failedLoad: false,
    warning: ''
  };
}

function valuesAreDefault(values: number[]): boolean {
  return values.length === 4 &&
    values[0] === DEFAULT_BATCH_VALUES[0] &&
    values[1] === DEFAULT_BATCH_VALUES[1] &&
    values[2] === DEFAULT_BATCH_VALUES[2] &&
    values[3] === DEFAULT_BATCH_VALUES[3];
}

export function applyStockPickToItem(
  item: BatchPhotoState,
  stock: Stock,
  films: Stock[],
  papers: Stock[],
  defaultFilm: string,
  defaultPaper: string
): boolean {
  if (!stock.id) {
    if (!item.film && !item.paper && valuesAreDefault(item.values)) return false;
    item.film = '';
    item.paper = '';
    item.lastColorPaper = defaultPaper;
    item.values = DEFAULT_BATCH_VALUES.slice();
    item.dirty = hasBatchGeometry(item) || item.borderId.length > 0 || item.pendingCropRatio.length > 0 || hasBatchTone(item);
    item.exported = false;
    return true;
  }

  if (stock.paper) {
    if (!item.film) {
      let chosenFilm = defaultFilm;
      if (stock.monochrome) {
        const mono = films.find((f: Stock) => f.id.length > 0 && f.monochrome);
        if (mono) chosenFilm = mono.id;
      }
      item.film = chosenFilm;
      item.paper = stock.id;
      if (!stock.monochrome) item.lastColorPaper = stock.id;
      item.dirty = true;
      item.exported = false;
      return true;
    }
    const itemFilm = films.find((s: Stock) => s.id === item.film);
    if (!itemFilm || itemFilm.reversal || itemFilm.monochrome !== stock.monochrome) return false;
    if (item.paper === stock.id) return false;
    item.paper = stock.id;
    if (!stock.monochrome) item.lastColorPaper = stock.id;
    item.dirty = true;
    item.exported = false;
    return true;
  }

  const currentPaper = papers.find((s: Stock) => s.id === item.paper);
  let nextPaper = item.paper;
  if (!nextPaper) {
    nextPaper = stock.monochrome ? stock.targetPrint : defaultPaper;
  } else if (!stock.reversal && currentPaper && stock.monochrome !== currentPaper.monochrome) {
    nextPaper = stock.monochrome ? stock.targetPrint : (item.lastColorPaper || defaultPaper);
  }
  if (item.film === stock.id && item.paper === nextPaper) return false;
  if (currentPaper && currentPaper.id && !currentPaper.monochrome) {
    item.lastColorPaper = currentPaper.id;
  }
  item.paper = nextPaper;
  item.film = stock.id;
  item.dirty = true;
  item.exported = false;
  return true;
}

export function shouldLiveSyncAdjustment(index: number): boolean {
  // Exposure (index 0) is lighting-dependent per photo; grain/halation/glare (1..3) link across the roll.
  return index >= 1 && index <= 3;
}

export function applyAdjustmentToItem(item: BatchPhotoState, index: number, value: number): boolean {
  if (!hasBatchMaterials(item) || index < 0 || index >= item.values.length) return false;
  if (item.values[index] === value) return false;
  item.values[index] = value;
  item.dirty = true;
  item.exported = false;
  return true;
}

export function applyToneToItem(item: BatchPhotoState, toneIndex: number, value: number): boolean {
  if (toneIndex < 0 || toneIndex >= item.tone.length) return false;
  const next = normalizeToneValue(value);
  if (item.tone[toneIndex] === next) return false;
  item.tone[toneIndex] = next;
  item.dirty = hasBatchMaterials(item) || hasBatchGeometry(item) || item.borderId.length > 0 ||
    item.pendingCropRatio.length > 0 || hasBatchTone(item);
  item.exported = false;
  return true;
}

export function applyBorderToItem(item: BatchPhotoState, borderId: string): boolean {
  if (item.borderId === borderId) return false;
  item.borderId = borderId;
  item.dirty = hasBatchMaterials(item) || hasBatchGeometry(item) || borderId.length > 0 ||
    item.pendingCropRatio.length > 0 || hasBatchTone(item);
  item.exported = false;
  return true;
}

export function resetBatchPhoto(item: BatchPhotoState, defaultPaper: string): void {
  item.film = '';
  item.paper = '';
  item.lastColorPaper = defaultPaper;
  item.values = DEFAULT_BATCH_VALUES.slice();
  item.tone = DEFAULT_TONE_VALUES.slice();
  item.borderId = '';
  item.geometry = emptyPhotoGeometry();
  item.pendingCropRatio = '';
  item.borderFramings.clear();
  item.dirty = false;
  item.exported = false;
}

export function applySyncFromSource(
  source: BatchPhotoState,
  target: BatchPhotoState,
  options: SyncOptions,
  ratioCalculator?: (g: PhotoGeometry, ratio: string, imageAspect: number) => PhotoGeometry
): boolean {
  let changed = false;

  if (options.materials) {
    if (!hasBatchMaterials(source)) {
      if (target.film || target.paper || target.lastColorPaper !== source.lastColorPaper) {
        target.film = '';
        target.paper = '';
        target.lastColorPaper = source.lastColorPaper;
        changed = true;
      }
      if (!options.effects && !options.exposure && !valuesAreDefault(target.values)) {
        target.values = DEFAULT_BATCH_VALUES.slice();
        changed = true;
      } else {
        if (!options.exposure && target.values[0] !== DEFAULT_BATCH_VALUES[0]) {
          target.values[0] = DEFAULT_BATCH_VALUES[0];
          changed = true;
        }
        if (!options.effects) {
          for (let i = 1; i < 4; i++) {
            if (target.values[i] !== DEFAULT_BATCH_VALUES[i]) {
              target.values[i] = DEFAULT_BATCH_VALUES[i];
              changed = true;
            }
          }
        }
      }
    } else {
      if (target.film !== source.film || target.paper !== source.paper || target.lastColorPaper !== source.lastColorPaper) {
        target.film = source.film;
        target.paper = source.paper;
        target.lastColorPaper = source.lastColorPaper;
        changed = true;
      }
    }
  }

  if (options.tone) {
    for (let i = 0; i < 3; i++) {
      const next = normalizeToneValue(source.tone[i] ?? 0);
      if (target.tone[i] !== next) {
        target.tone[i] = next;
        changed = true;
      }
    }
  }

  if (options.effects) {
    for (let i = 1; i < 4; i++) {
      if (target.values[i] !== source.values[i]) {
        target.values[i] = source.values[i];
        changed = true;
      }
    }
  }

  if (options.exposure) {
    if (target.values[0] !== source.values[0]) {
      target.values[0] = source.values[0];
      changed = true;
    }
  }

  if (options.border) {
    if (target.borderId !== source.borderId) {
      target.borderId = source.borderId;
      changed = true;
    }
  }

  if (options.cropRatio) {
    const ratio = source.geometry.ratio;
    if (ratio === 'free') {
      const nextGeom: PhotoGeometry = {
        angle: target.geometry.angle,
        ratio: 'free',
        left: 0,
        top: 0,
        right: 1,
        bottom: 1
      };
      if (!geometryEquals(target.geometry, nextGeom) || target.pendingCropRatio.length > 0 || target.borderFramings.size > 0) {
        target.geometry = nextGeom;
        target.pendingCropRatio = '';
        target.borderFramings.clear();
        changed = true;
      }
    } else if (target.widthPx > 0 && target.heightPx > 0 && ratioCalculator) {
      const totalRotation = (target.rawRotation + target.geometry.angle) % 360;
      const sideways = totalRotation % 180 !== 0;
      const aspect = sideways ? target.heightPx / target.widthPx : target.widthPx / target.heightPx;
      const baseGeom: PhotoGeometry = {
        angle: target.geometry.angle,
        ratio: 'free',
        left: 0,
        top: 0,
        right: 1,
        bottom: 1
      };
      const nextGeom = ratioCalculator(baseGeom, ratio, aspect);
      if (!geometryEquals(target.geometry, nextGeom) || target.pendingCropRatio.length > 0 || target.borderFramings.size > 0) {
        target.geometry = nextGeom;
        target.pendingCropRatio = '';
        target.borderFramings.clear();
        changed = true;
      }
    } else {
      if (target.pendingCropRatio !== ratio || target.borderFramings.size > 0) {
        target.pendingCropRatio = ratio;
        target.borderFramings.clear();
        changed = true;
      }
    }
  }

  if (changed) {
    target.dirty = hasBatchMaterials(target) || hasBatchGeometry(target) || target.borderId.length > 0 ||
      target.pendingCropRatio.length > 0 || hasBatchTone(target);
    target.exported = false;
  }
  return changed;
}

export function mergeBatchUris(
  existingUris: string[],
  incomingUris: string[],
  maxCount: number = BATCH_MAX_PHOTOS
): MergeBatchResult {
  const added: string[] = [];
  let duplicateCount = 0;
  let truncatedCount = 0;
  for (const uri of incomingUris) {
    if (!uri) continue;
    if (existingUris.includes(uri) || added.includes(uri)) {
      duplicateCount++;
    } else if (existingUris.length + added.length >= maxCount) {
      truncatedCount++;
    } else {
      added.push(uri);
    }
  }
  return { added, duplicateCount, truncatedCount };
}

export function nextActiveIndexAfterRemoval(
  currentIndex: number,
  totalCount: number,
  removedIndices: number[]
): number {
  const removed = new Set<number>();
  for (const idx of removedIndices) {
    if (Number.isInteger(idx) && idx >= 0 && idx < totalCount) removed.add(idx);
  }
  const remaining: number[] = [];
  for (let i = 0; i < totalCount; i++) {
    if (!removed.has(i)) remaining.push(i);
  }
  if (remaining.length === 0) return -1;
  const keptPos = remaining.indexOf(currentIndex);
  if (keptPos >= 0) return keptPos;
  const nextGreater = remaining.findIndex((idx: number) => idx > currentIndex);
  return nextGreater >= 0 ? nextGreater : remaining.length - 1;
}

export function summarizeBatchExport(items: BatchPhotoState[], selectedIndices?: number[]): BatchExportSummary {
  const targetIndices: number[] = [];
  if (selectedIndices) {
    const seen = new Set<number>();
    for (const idx of selectedIndices) {
      if (Number.isInteger(idx) && idx >= 0 && idx < items.length && !seen.has(idx)) {
        seen.add(idx);
        targetIndices.push(idx);
      }
    }
    targetIndices.sort((a: number, b: number) => a - b);
  } else {
    for (let i = 0; i < items.length; i++) targetIndices.push(i);
  }

  const exportableIndices: number[] = [];
  const skippedRawIndices: number[] = [];
  const skippedUneditedIndices: number[] = [];
  const skippedFailedIndices: number[] = [];

  for (const idx of targetIndices) {
    const item = items[idx];
    if (item.failedLoad) {
      skippedFailedIndices.push(idx);
    } else if (canExportBatchItem(item)) {
      exportableIndices.push(idx);
    } else if (item.linear && !hasBatchMaterials(item)) {
      skippedRawIndices.push(idx);
    } else {
      skippedUneditedIndices.push(idx);
    }
  }

  return {
    targetIndices,
    exportableIndices,
    skippedRawIndices,
    skippedUneditedIndices,
    skippedFailedIndices
  };
}

export function countUnsavedPhotos(items: BatchPhotoState[]): number {
  let count = 0;
  for (const item of items) {
    if (item.dirty) count++;
  }
  return count;
}
