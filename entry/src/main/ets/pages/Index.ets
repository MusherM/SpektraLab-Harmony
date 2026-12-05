import { EDITOR_CORNER_RADIUS as CORNER_RADIUS } from '../common/EditorTheme';
import { CropEditor } from './CropEditor';
import { editedPhoto, fullPhoto, geometryMap, hasCrop, PhotoGeometry, selectRatio } from '../common/PhotoGeometry';
import { FormatPhotoPicker } from './FormatPhotoPicker';
import { HomeGallery, HomeRecipe } from './HomeGallery';
import { AppUpdates } from './AppUpdates';
import { exportTitle } from '../common/MaterialNames';
import { BorderFraming, centeredBorderFraming } from '../common/BorderFraming';
import { materialOrder, moveVisibleMaterial } from '../common/MaterialOrder';
import { preferences } from '@kit.ArkData';
import { horizontalAdjustment } from '../common/InteractionRules';
import {
  computeWordmarkHoldProgress,
  isWordmarkTouchCancelled,
  shouldPulseWordmarkHoldHint,
  shouldTriggerWordmarkCredits
} from '../common/CreditsRules';
import { vibrator } from '@kit.SensorServiceKit';
import { AppLog } from '../common/AppLog';
import { AppReviewService } from '../common/AppReviewService';
import { exportMime, exportExtension } from '../common/ExportFormat';
import { ExportQuality, isFastExport, normalizeExportQuality } from '../common/ExportQuality';
import { straightPhotoPixels } from '../common/PhotoPixels';
import { rawPreviewRotation, orientedPixelMap } from '../common/RawOrientation';
import { rawDecodeHint, keepsRawReason } from '../common/RawDecodeRules';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { colorSpaceManager, drawing } from '@kit.ArkGraphics2D';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo as fs, fileUri, picker } from '@kit.CoreFileKit';
import { taskpool, util } from '@kit.ArkTS';
import { availableFrameBorders, borderAperture, BUILT_IN_FRAME_BORDERS, composeBorder, FrameBorder, loadBorderOverlay, NO_FRAME } from './FrameBorders';
import { FrameBorderCard } from './FrameBorderCard';
import { BatchAlbumTargets } from '../common/BatchAlbumTargets';
import { ExportAttempt, isGalleryPermissionError } from '../common/ExportAttempt';
import { MaterialPager } from './MaterialPager';
import { materialFanPlacement, FanPlacement } from '../common/MaterialPagerRules';
import {
  BATCH_MAX_PHOTOS,
  BatchExportSummary,
  BatchPhotoState,
  DEFAULT_BATCH_VALUES,
  Stock,
  SyncOptions,
  applyAdjustmentToItem,
  applyBorderToItem,
  applyStockPickToItem,
  applySyncFromSource,
  applyToneToItem,
  canExportBatchItem,
  clonePhotoGeometry,
  countUnsavedPhotos,
  createBatchPhoto,
  hasBatchMaterials,
  hasBatchTone,
  isKnownPhotoFilename,
  isKnownRawFilename,
  mergeBatchUris,
  nextActiveIndexAfterRemoval,
  resetBatchPhoto,
  shouldLiveSyncAdjustment,
  summarizeBatchExport
} from '../common/BatchRules';
import {
  BATCH_HOT_PIN_WINDOW,
  BATCH_HOT_RAM_CACHE_COUNT,
  BATCH_PRECOMPUTE_MAX_UNCOMPACTED,
  BATCH_PRECOMPUTE_PHOTO_DECODE_CONCURRENCY,
  BATCH_PRECOMPUTE_POSTPROCESS_CONCURRENCY,
  BATCH_PRECOMPUTE_RAW_DECODE_CONCURRENCY,
  BATCH_PRECOMPUTE_RAW_MAX_UNCOMPACTED,
  BATCH_PRELOAD_MAX_AHEAD,
  BATCH_STAGE_CACHE_MAX_BYTES,
  BATCH_STAGE_CACHE_MAX_ITEMS,
  BORDER_OVERLAY_CACHE_MAX_ITEMS,
  BrowseDirection,
  CachedPhotoKeysSnapshot,
  ExpectedPhotoCacheKeys,
  FinalCacheLayer,
  LruCacheIndex,
  PhotoCacheReadiness,
  PrecomputeCandidate,
  PrecomputeOrderContext,
  VisibleIndexRange,
  computeExpectedCacheKeys,
  directionalNeighborIndices,
  estimatePixelMapBytes,
  evaluatePhotoCacheReadiness,
  framedCacheKey,
  framingCacheKey,
  geometryCacheKey,
  isFinalLayerReady,
  planPrecomputeCandidates,
  renderCacheKey,
  resolveBrowseDirection,
  resolveFinalCacheLayer,
  tonedCacheKey
} from '../common/BatchCacheRules';
import {
  DEFAULT_TONE_VALUES,
  TONE_MAX,
  TONE_MIN,
  applyToneToRgbaBuffer,
  buildToneColorMatrix,
  formatToneValue,
  hasToneAdjustments,
  normalizeToneValue,
  toneCacheKey
} from '../common/ToneAdjustments';
import { BatchFilmstrip } from './BatchFilmstrip';
import { BatchSyncSheet } from './BatchSyncSheet';
import { BatchContactSheet } from './BatchContactSheet';
import { BatchExportModal } from './BatchExportModal';
import nativeEngine, { RawFrame } from 'libspektralab.so';

import { curves, uiMaterial } from '@kit.ArkUI';

let resourceCleanup: Promise<void> = Promise.resolve();

const DEFAULT_FILM: string = 'kodak_portra_400';
const DEFAULT_PAPER: string = 'kodak_portra_endura';

const HANDLE_HEIGHT: number = 44;
const COLLAPSED_HEIGHT: number = HANDLE_HEIGHT + 12;
const BORDER_TAB: number = 2;
const ADJUST_TAB: number = 3;
const IDENTITY_COLOR_FILTER: ColorFilter = new ColorFilter([
  1, 0, 0, 0, 0,
  0, 1, 0, 0, 0,
  0, 0, 1, 0, 0,
  0, 0, 0, 1, 0
]);

interface MaterialPage {
  id: string;
  name: string;
  stock?: Stock;
  border?: FrameBorder;
}

interface DecodedPixelMapFrame {
  pixelMap: image.PixelMap;
  width: number;
  height: number;
}

interface CachedPhotoEntry {
  id: string;
  uri: string;
  input?: ArrayBuffer;
  linear: boolean;
  widthPx: number;
  heightPx: number;
  rawRotation: number;
  warning: string;
  original?: image.PixelMap;
  croppedOriginal?: image.PixelMap;
  croppedOriginalKey: string;
  originalFromDisk?: boolean;
  preview?: image.PixelMap;
  previewKey: string;
  croppedPreview?: image.PixelMap;
  croppedPreviewKey: string;
  tonedFull?: image.PixelMap;
  tonedFullKey: string;
  croppedToned?: image.PixelMap;
  croppedTonedKey: string;
  framed?: image.PixelMap;
  framedKey: string;
  compacted: boolean;
  estimatedBytes: number;
}

interface DiskCachedPhotoEntry {
  id: string;
  uri: string;
  linear: boolean;
  widthPx: number;
  heightPx: number;
  rawRotation: number;
  warning: string;
  finalLayer: FinalCacheLayer;
  croppedOriginalKey: string;
  previewKey: string;
  croppedPreviewKey: string;
  tonedFullKey: string;
  croppedTonedKey: string;
  framedKey: string;
  filePath: string;
  fileBytes: number;
}

interface HydrationNeed {
  needInput?: boolean;
  needOriginal?: boolean;
  needPreview?: boolean;
  needTone?: boolean;
}

@Component
struct DevelopingFilm {
  prominent: boolean = false;
  onSaveHelp: () => void = () => {};
  @Prop @Watch('resetSaveHelp') label: string = '正在冲印';
  @State private angle: number = 0;
  @State private helpVisible: boolean = false;
  private helpTimer: number = -1;

  aboutToAppear(): void { this.resetSaveHelp(); }

  aboutToDisappear(): void {
    if (this.helpTimer !== -1) clearTimeout(this.helpTimer);
    this.helpTimer = -1;
  }

  private resetSaveHelp(): void {
    if (this.helpTimer !== -1) clearTimeout(this.helpTimer);
    this.helpTimer = -1;
    this.helpVisible = false;
    if (this.label !== '正在保存') return;
    this.helpTimer = setTimeout(() => {
      this.helpTimer = -1;
      this.getUIContext().animateTo({duration: 280, curve: Curve.EaseOut}, () => {
        this.helpVisible = true;
      });
    }, 3000);
  }

  @Builder
  saveHelp() {
    Button({type: ButtonType.Circle}) {
      Text('?').fontSize(11).fontWeight(FontWeight.Medium).fontColor('#A6A3A0')
        .width(16).height(16).textAlign(TextAlign.Center)
        .border({width: 1, color: '#85827F'}).borderRadius(8)
    }.width(22).height(22).backgroundColor(Color.Transparent)
      .opacity(this.helpVisible ? 1 : 0).translate({x: this.helpVisible ? 1.5 : -4.5})
      .enabled(this.helpVisible).accessibilityLevel(this.helpVisible ? 'yes' : 'no')
      .accessibilityText('保存耗时说明')
      .id('save-help-button')
      .onClick(() => { this.onSaveHelp(); })
  }

  @Builder
  aperture() {
    Image($r('app.media.developing_aperture'))
      .width(this.prominent ? 48 : 22).height(this.prominent ? 48 : 22)
      .rotate({angle: this.angle})
      .onAppear(() => {
        this.getUIContext().animateTo({duration: 3600, iterations: -1, curve: Curve.Linear}, () => {
          this.angle = 360;
        })
      })
  }

  build() {
    if (this.prominent) {
      Column({space: 14}) {
        this.aperture()
        Text(this.label).fontSize(15).fontWeight(FontWeight.Medium).fontColor('#E8DFD3')
      }
    } else {
      Row({space: 8}) {
        this.aperture()
        Text(this.label).fontSize(13).lineHeight(16).fontWeight(FontWeight.Medium).fontColor('#F3EBDF')
          .translate({x: this.label === '正在保存' ? (this.helpVisible ? 1.5 : (22 + 8) / 2) : 0})
        if (this.label === '正在保存') { this.saveHelp() }
      }.padding({left: 10, right: 14, top: 7, bottom: 7})
        .backgroundColor('#ED242323').borderRadius(20).border({width: 0.5, color: '#50D6B78D'})
    }
  }
}

@Concurrent
function renderPixels(path: string, input: ArrayBuffer, width: number, height: number,
  params: string, linear: boolean, rotation: number, geometry: PhotoGeometry, operation: number,
  fastMode: boolean, tone?: number[], preservePreviewCache?: boolean): image.PixelMap {
  const preserve = preservePreviewCache === true;
  const rgba = linear
    ? nativeEngine.renderLinear(path, input, width, height, params, operation, fastMode, preserve)
    : nativeEngine.render(path, input, width, height, params, operation, fastMode, preserve);
  if (tone && tone.length >= 3) {
    applyToneToRgbaBuffer(rgba, tone[0], tone[1], tone[2]);
  }
  return geometryMap(rgba, width, height, rotation, geometry);
}

@Concurrent
function renderTonedMap(rgba: ArrayBuffer, width: number, height: number, rotation: number,
  geometry: PhotoGeometry, tone: number[]): image.PixelMap {
  if (tone.length >= 3) {
    applyToneToRgbaBuffer(rgba, tone[0], tone[1], tone[2]);
  }
  return geometryMap(rgba, width, height, rotation, geometry);
}

@Concurrent
function frameExport(photo: image.PixelMap, border: FrameBorder, overlay: image.PixelMap | undefined,
  film: string, framing: BorderFraming | undefined): image.PixelMap {
  return composeBorder(photo, border, overlay, film, 0, framing);
}

@Concurrent
function clearNativeResources(releaseEngine: boolean): void { nativeEngine.clearResources(releaseEngine); }

@Concurrent
function decodeRaw(fd: number, cacheDir: string, operation: number, needDisplay?: boolean, needLinear?: boolean): RawFrame {
  return nativeEngine.decodeRaw(fd, cacheDir, operation, needDisplay !== false, needLinear !== false);
}

@Concurrent
function predecodeRaw(fd: number, cacheDir: string, operation: number, fastMode: boolean): boolean {
  return nativeEngine.predecodeRaw(fd, cacheDir, operation, fastMode);
}

@Concurrent
function renderRawPrint(path: string, fd: number, params: string, cacheDir: string, rotation: number,
  geometry: PhotoGeometry, operation: number, fastMode: boolean, tone?: number[]): image.PixelMap {
  const frame = nativeEngine.renderRaw(path, fd, params, cacheDir, operation, fastMode);
  if (tone && tone.length >= 3) {
    applyToneToRgbaBuffer(frame.pixels, tone[0], tone[1], tone[2]);
  }
  return geometryMap(frame.pixels, frame.width, frame.height, rotation, geometry);
}

@CustomDialog
struct LeaveEditorDialog {
  controller: CustomDialogController;
  title: string = '放弃本次调整？';
  detail: string = '未保存的调整将丢失，原照片会保留。';
  getTitle?: () => string;
  getDetail?: () => string;
  confirmLabel: string = '放弃调整';
  keepLabel: string = '继续编辑';
  keep: () => void = () => {};
  discard: () => void = () => {};

  build() {
    Column({space: 12}) {
      Text(this.getTitle ? this.getTitle() : this.title).fontSize(20).fontWeight(FontWeight.Medium).fontColor('#F2ECE5')
      Text(this.getDetail ? this.getDetail() : this.detail).fontSize(14).fontColor('#C8BEB2')
      Row({space: 10}) {
        Button(this.confirmLabel, {type: ButtonType.Normal})
          .layoutWeight(1).height(44).borderRadius(CORNER_RADIUS).backgroundColor('#343233').fontColor('#ECE5DC')
          .onClick(() => { this.discard(); this.controller.close(); })
        Button(this.keepLabel, {type: ButtonType.Normal})
          .layoutWeight(1).height(44).borderRadius(CORNER_RADIUS).backgroundColor('#EFBD70').fontColor('#32271D')
          .defaultFocus(true).onClick(() => { this.keep(); this.controller.close(); })
      }.width('100%').margin({top: 10})
    }.width('88%').constraintSize({maxWidth: 360}).alignItems(HorizontalAlign.Start)
      .padding(22).borderRadius(16).backgroundColor('#242426').border({width: 0.5, color: '#50473F'})
  }
}

@Entry
@Component
struct Index {
  @StorageProp('exportFormat') private exportFormat: string = 'JPEG';
  @StorageLink('exportQuality') private exportQuality: string = 'HIGH';
  @StorageProp('darkroomTop') private topInset: number = 0;
  @StorageProp('darkroomBottom') private bottomInset: number = 0;
  @StorageProp('darkroomLeft') private leftInset: number = 0;
  @StorageProp('darkroomRight') private rightInset: number = 0;
  @State private films: Stock[] = [];
  @State private papers: Stock[] = [];
  @State private film: string = '';
  @State private paper: string = '';
  @State private preview: image.PixelMap | undefined = undefined;
  @State private busy: boolean = true;
  @State private message: string = '';
  @State private saveHelpOpen: boolean = false;
  private sourceUri: string = '';
  private sourceName: string = '';
  private pendingRecipe: HomeRecipe | undefined = undefined;
  @State private homeCardIndex: number = 0;
  private assets: string = '';
  private input: ArrayBuffer | undefined = undefined;
  private linear: boolean = false;
  private rawRotation: number = 0;
  private widthPx: number = 0;
  private heightPx: number = 0;

  private editorActive: boolean = false;
  private reviewTimer: number = -1;
  private predecodeTimer: number = -1;
  private predecodeOperation: number = 0;
  private predecodeRevision: number = 0;
  @State private creditsTransition: boolean = false;
  private creditsTransitionTimer: number = -1;

  pageTransition() {
    if (this.creditsTransition) {
      PageTransitionExit({ type: RouteType.Push, duration: 280, curve: Curve.EaseOut })
        .translate({ x: 0, y: 0 })
        .scale({ x: 1, y: 1 })
        .opacity(1);
      PageTransitionEnter({ type: RouteType.Pop, duration: 420, curve: Curve.EaseInOut })
        .translate({ x: 0, y: 0 })
        .scale({ x: 1, y: 1 })
        .opacity(1);
    }
  }

  private clearCreditsTransitionTimer(): void {
    if (this.creditsTransitionTimer !== -1) {
      clearTimeout(this.creditsTransitionTimer);
      this.creditsTransitionTimer = -1;
    }
  }

  aboutToAppear(): void { this.editorActive = true; this.prepare(); }

  onPageShow(): void {
    if (this.creditsTransition) {
      this.clearCreditsTransitionTimer();
      this.creditsTransitionTimer = setTimeout(() => {
        this.creditsTransitionTimer = -1;
        this.creditsTransition = false;
      }, 480);
    }
    if (this.editorActive && this.linear && this.sourceUri && !this.importing && !this.exportAttempt &&
      !this.exportModalOpen) {
      this.scheduleRawPredecode(200);
    }
  }

  onPageHide(): void {
    this.cancelReviewPrompt();
    this.cancelWordmarkHold();
  }

  aboutToDisappear(): void {
    this.editorActive = false;
    this.clearCreditsTransitionTimer();
    this.cancelReviewPrompt();
    this.cancelWordmarkHold();
    this.cancelRawPredecode();
    this.cancelActiveHydration();
    this.stopImport();
    this.importRevision++;
    this.stopPreview(false);
    this.batchExportCancelled = true;
    if (this.batchExportAttempt) {
      this.batchExportAttempt.cancelled = true;
      nativeEngine.cancelOperation(this.batchExportAttempt.nativeOperation);
    }
    if (this.exportAttempt && !this.exportAttempt.committing) this.finishSaveConfirmation(true);
    this.resumeSaveAuthorization();
    this.clearTransientMessageTimer();
    this.clearAllPhotoCache();
    this.clearBorderOverlayCache();
    this.clearAllThumbs();
    this.batchItems = [];
    this.releaseNativeResources();
  }

  private cancelRawPredecode(): void {
    if (this.predecodeTimer !== -1) {
      clearTimeout(this.predecodeTimer);
      this.predecodeTimer = -1;
    }
    this.predecodeRevision++;
    if (this.predecodeOperation) {
      nativeEngine.cancelOperation(this.predecodeOperation);
    }
  }

  private scheduleRawPredecode(delayMs: number = 350): void {
    this.cancelRawPredecode();
    // Skip speculative full-res RAW pre-decode in multi-photo batch mode to keep peak RAM < 300 MB;
    // full-res RAW will still be decoded on demand during export.
    if (!this.editorActive || !this.linear || !this.sourceUri || this.importing || this.exportAttempt || this.isBatch()) return;
    const revision = this.predecodeRevision;
    const uri = this.sourceUri;
    const quality = normalizeExportQuality(this.exportQuality);
    const fastExport = isFastExport(quality);
    this.predecodeTimer = setTimeout(() => {
      this.predecodeTimer = -1;
      if (revision !== this.predecodeRevision || !this.editorActive || !this.linear ||
        this.sourceUri !== uri || this.importing || this.exportAttempt) return;
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const cacheDir = ctx.cacheDir;
      const op = nativeEngine.beginOperation();
      this.predecodeOperation = op;
      const started = Date.now();
      let file: fs.File | undefined;
      try {
        file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
        const task = new taskpool.Task(predecodeRaw, file.fd, cacheDir, op, fastExport);
        void taskpool.execute(task, taskpool.Priority.LOW).then((ok: Object) => {
          if (ok === true && revision === this.predecodeRevision && this.sourceUri === uri) {
            AppLog.record('RAW predecode ready quality=' + quality + ' ms=' + (Date.now() - started));
          }
        }).catch(() => {
          // Ignore background pre-decode cancellations and errors; Save will decode if needed.
        }).finally(() => {
          try { if (file) fs.closeSync(file); } catch (_) {}
          nativeEngine.endOperation(op);
          if (this.predecodeOperation === op) {
            this.predecodeOperation = 0;
            if (this.editorActive && this.isBatch()) this.queueBatchPrecomputePump(this.preloadGen);
          }
        });
      } catch (_) {
        try { if (file) fs.closeSync(file); } catch (_) {}
        nativeEngine.endOperation(op);
        if (this.predecodeOperation === op) this.predecodeOperation = 0;
      }
    }, delayMs);
  }

  private releaseNativeResources(): void {
    if (this.busy || this.renderInFlight) return;
    resourceCleanup = resourceCleanup.then(async () => {
      await taskpool.execute(new taskpool.Task(clearNativeResources, true));
    }).catch((err: BusinessError) => {
      AppLog.failure('release resources', err);
    });
  }

  private async prepare(): Promise<void> {
    this.busy = true; this.message = '';
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const rm = ctx.resourceManager;
      const decoder = util.TextDecoder.create('utf-8');
      const stocks: Stock[] = JSON.parse(decoder.decodeWithStream(await rm.getRawFileContent('stocks.json'))) as Stock[];
      if (!this.editorActive) return;
      this.films = stocks.filter((s: Stock) => !s.paper).sort((a: Stock, b: Stock) => a.group.localeCompare(b.group));
      this.papers = stocks.filter((s: Stock) => s.paper);
      this.films.unshift({id: '', name: '未选中', paper: false, group: '', reversal: false,
        monochrome: false, targetPrint: DEFAULT_PAPER});
      this.papers.unshift({id: '', name: '未选中', paper: true, group: '', reversal: false,
        monochrome: false, targetPrint: DEFAULT_PAPER});
      this.loadMaterialOrder(ctx);
      const dir = ctx.filesDir + '/assets-v1';
      const readyPath = dir + '/ready';
      const stamp = decoder.decodeWithStream(await rm.getRawFileContent('engine-stamp.txt')).trim();
      let currentStamp = '';
      if (fs.accessSync(readyPath)) {
        try { currentStamp = fs.readTextSync(readyPath).trim(); } catch (_) { currentStamp = ''; }
      }
      if (!stamp || currentStamp !== stamp) {
        if (fs.accessSync(readyPath)) fs.unlinkSync(readyPath);
        const list = decoder.decodeWithStream(await rm.getRawFileContent('engine-files.txt')).trim().split('\n');
        for (const name of list) {
          const target = dir + '/' + name;
          const parent = target.substring(0, target.lastIndexOf('/'));
          if (!fs.accessSync(parent)) fs.mkdirSync(parent, true);
          const bytes = await rm.getRawFileContent(name);
          if (!this.editorActive) return;
          const file = fs.openSync(target, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
          try {
            if (fs.writeSync(file.fd, bytes.slice().buffer) !== bytes.byteLength) throw new Error('资源写入不完整');
          } finally { fs.closeSync(file); }
        }
        const marker = fs.openSync(readyPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
        try { fs.writeSync(marker.fd, stamp); } finally { fs.closeSync(marker); }
      }
      this.assets = dir + '/engine';
      AppLog.record('assets ready');
    } catch (err) { this.message = '材料库加载失败'; AppLog.failure('assets', err as BusinessError); console.error('SpektraLab assets: ' + String(err)); }
    finally { this.busy = false; }
  }

  @State private original?: image.PixelMap = undefined;
  @State private compare: boolean = false;
  @State private zoom: number = 1;
  @State private dx: number = 0;
  @State private dy: number = 0;
  @State private tab: number = 0;
  @State private panel: number = 1;
  @State private panelPosition: number = 1;
  @State private windowWidth: number = 0;
  @State private windowHeight: number = 780;
  private dragStart: number = 1;
  private readonly tabMaterial: uiMaterial.ImmersiveMaterial = new uiMaterial.ImmersiveMaterial({
    style: uiMaterial.ImmersiveStyle.THIN, interactive: true
  });

  private wide(): boolean {
    return this.windowWidth >= 600;
  }

  private libraryProgress(): number {
    return Math.max(0, Math.min(1, this.panelPosition - 1));
  }

  private compactHeight(): number {
    return Math.min(310, this.windowHeight * 0.45) + HANDLE_HEIGHT - 2 + (this.isBatch() ? 36 : 0);
  }

  private panelHeight(): number {
    const compact = this.compactHeight();
    return this.panelPosition <= 1 ? COLLAPSED_HEIGHT + (compact - COLLAPSED_HEIGHT) * this.panelPosition :
      compact + (this.windowHeight * 0.63 - compact) * (this.panelPosition - 1);
  }

  private snapPanel(target: number): void {
    if (target !== 1) this.hideFan();
    this.panel = target;
    this.updateMaterialOrderHint();
    this.getUIContext().animateTo({curve: curves.interpolatingSpring(0, 1, 245, 23)}, () => {
      this.panelPosition = target;
    });
  }
  @State private rendering: boolean = false;
  private renderInFlight: boolean = false;
  private previewMarkDirty: boolean = true;
  private previewOperation: number = 0;
  @State private matched: boolean = false;
  @State private values: number[] = [0, 1, 1, 1];
  @State private tone: number[] = DEFAULT_TONE_VALUES.slice();
  private goodTone: number[] = DEFAULT_TONE_VALUES.slice();
  @State private tonedFull?: image.PixelMap = undefined;
  @State private croppedToned?: image.PixelMap = undefined;
  @State private toneDragging: boolean = false;
  @State private toneRendering: boolean = false;
  private toneRenderInFlight: boolean = false;
  private toneVersion: number = 0;
  private pinchStart: number = 1;
  private panX: number = 0;
  private panY: number = 0;
  @State private extentX: number = 0;
  @State private extentY: number = 0;
  private version: number = 0;
  private materialRequest: number = 0;
  private dirty: boolean = false;
  private retryFilm: string = '';
  private retryPaper: string = '';
  private retryValues: number[] = [];
  private goodFilm: string = this.film;
  private goodPaper: string = this.paper;
  private goodValues: number[] = [0, 1, 1, 1];
  private readonly labels: string[] = ['曝光', '颗粒', '光晕', '眩光'];
  private readonly limits: number[] = [3, 2, 4, 30];
  private readonly toneLabels: string[] = ['色温', '对比度', '饱和度'];
  private readonly toneIds: string[] = ['temperature', 'contrast', 'saturation'];

  private filmProfile(id: string): Stock {
    return this.films.find((stock: Stock) => stock.id === id)!;
  }

  // Native full-resolution exports automatically enable 256-row striping above 4 MP.
  private paramsFor(film: string, paper: string, linear: boolean, values: number[]): string {
    return JSON.stringify({ product_defaults: true, film_stock: film, print_stock: paper, scan_film: this.filmProfile(film).reversal,
      exposure_compensation_ev: values[0], grain_active: true, grain_amount: values[1],
      halation_active: true, halation_amount: values[2], glare_active: true, glare_amount: values[3],
      auto_exposure: true, auto_exposure_method: 'balanced',
      input_color_space: linear ? 'ProPhoto RGB' : 'sRGB', input_cctf_decoding: !linear,
      output_color_space: 'sRGB', output_cctf_encoding: true,
      striped: false, strip_rows: 0 });
  }

  private params(film: string, paper: string, linear: boolean): string {
    return this.paramsFor(film, paper, linear, this.values);
  }

  private hasPendingBatchPrecompute(): boolean {
    if (this.batchItems.length <= 1) return false;
    for (const item of this.batchItems) {
      if (item.id === this.stagePhotoId || item.failedLoad) continue;
      const expected = this.expectedKeysForItem(item);
      const cached = this.photoCache.get(item.id);
      if (cached && isFinalLayerReady(item, this.snapshotForCachedEntry(cached), expected)) continue;
      const disk = this.diskPreviewCache.get(item.id);
      if (disk && isFinalLayerReady(item, this.snapshotForDiskEntry(disk), expected)) continue;
      return true;
    }
    return false;
  }

  private async pixels(input: ArrayBuffer, w: number, h: number, linear: boolean,
    film: string, paper: string, operation: number): Promise<image.PixelMap> {
    const pixels = input.slice(0);
    const noTone: number[] = [];
    const transientOneshot = this.hasPendingBatchPrecompute();
    if (transientOneshot) this.batchGpuPoolDirty = true;
    const task = new taskpool.Task(renderPixels, this.assets, pixels, w, h,
      this.params(film, paper, linear), linear, this.rawRotation, fullPhoto(), operation, true,
      noTone, transientOneshot);
    task.setTransferList([pixels]);
    return await taskpool.execute(task) as image.PixelMap;
  }

  private async applyExifOrientation(source: image.ImageSource, map: image.PixelMap,
    cancelled?: () => boolean): Promise<void> {
    let orientation = '1';
    try { orientation = await source.getImageProperty(image.PropertyKey.ORIENTATION); } catch (_) {}
    if (cancelled && cancelled()) throw new Error('Photo decode cancelled');
    const names = ['Top-left', 'Top-right', 'Bottom-right', 'Bottom-left', 'Left-top', 'Right-top', 'Right-bottom', 'Left-bottom'];
    const o = Number(orientation) || names.indexOf(orientation) + 1;
    if (o === 2 || o === 5 || o === 7) await map.flip(true, false);
    if (o === 4) await map.flip(false, true);
    if (o === 3) await map.rotate(180);
    if (o === 5 || o === 8) await map.rotate(270);
    if (o === 6 || o === 7) await map.rotate(90);
  }

  private async readPhotoPixelMapOnly(fd: number, cancelled: () => boolean, preview: boolean = true): Promise<DecodedPixelMapFrame> {
    const source = image.createImageSource(fd);
    try {
      const info = await source.getImageInfo();
      if (cancelled()) throw new Error('Photo decode cancelled');
      const scale = preview ? Math.min(1, 1600 / Math.max(info.size.width, info.size.height)) : 1;
      const size: image.Size = { width: Math.max(1, Math.round(info.size.width * scale)),
        height: Math.max(1, Math.round(info.size.height * scale)) };
      const map = await source.createPixelMap({ desiredSize: size, editable: true,
        desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
        desiredDynamicRange: image.DecodingDynamicRange.SDR });
      try {
        if (cancelled()) throw new Error('Photo decode cancelled');
        let alreadySrgb = false;
        try {
          alreadySrgb = map.getColorSpace().getColorSpaceName() === colorSpaceManager.ColorSpace.SRGB;
        } catch (_) {}
        if (!alreadySrgb) {
          await map.applyColorSpace(colorSpaceManager.create(colorSpaceManager.ColorSpace.SRGB));
        }
        await this.applyExifOrientation(source, map, cancelled);
        const decoded = await map.getImageInfo();
        return { pixelMap: map, width: decoded.size.width, height: decoded.size.height };
      } catch (err) {
        await map.release();
        throw err instanceof Error ? err : new Error(String(err));
      }
    } finally { await source.release(); }
  }

  private async readPhoto(fd: number, preview: boolean, cancelled: () => boolean): Promise<RawFrame> {
    const source = image.createImageSource(fd);
    try {
      const info = await source.getImageInfo();
      if (cancelled()) throw new Error('Photo decode cancelled');
      const scale = preview ? Math.min(1, 1600 / Math.max(info.size.width, info.size.height)) : 1;
      const size: image.Size = { width: Math.max(1, Math.round(info.size.width * scale)),
        height: Math.max(1, Math.round(info.size.height * scale)) };
      const map = await source.createPixelMap({ desiredSize: size, editable: true,
        desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
        desiredDynamicRange: image.DecodingDynamicRange.SDR });
      try {
        if (cancelled()) throw new Error('Photo decode cancelled');
        // Convert pixels before discarding the source's ICC/color-space metadata; skip
        // redundant DMA colorspace copy when the decoded PixelMap is already sRGB.
        let alreadySrgb = false;
        try {
          alreadySrgb = map.getColorSpace().getColorSpaceName() === colorSpaceManager.ColorSpace.SRGB;
        } catch (_) {}
        if (!alreadySrgb) {
          await map.applyColorSpace(colorSpaceManager.create(colorSpaceManager.ColorSpace.SRGB));
        }
        await this.applyExifOrientation(source, map, cancelled);
        const decoded = await map.getImageInfo();
        const actual = decoded.size;
        const buf = new ArrayBuffer(actual.width * actual.height * 4);
        await map.readPixelsToBuffer(buf);
        straightPhotoPixels(buf, decoded.alphaType === image.AlphaType.PREMUL);
        return { pixels: buf, width: actual.width, height: actual.height };
      } finally { await map.release(); }
    } finally { await source.release(); }
  }

  private async readThumbFromUri(uri: string): Promise<image.PixelMap | undefined> {
    let file: fs.File | undefined;
    try {
      file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
      const source = image.createImageSource(file.fd);
      try {
        const info = await source.getImageInfo();
        const scale = Math.min(1, 200 / Math.max(1, info.size.width, info.size.height));
        const size: image.Size = {
          width: Math.max(1, Math.round(info.size.width * scale)),
          height: Math.max(1, Math.round(info.size.height * scale))
        };
        const map = await source.createPixelMap({
          desiredSize: size, editable: true,
          desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
          desiredDynamicRange: image.DecodingDynamicRange.SDR
        });
        try {
          await map.applyColorSpace(colorSpaceManager.create(colorSpaceManager.ColorSpace.SRGB));
          await this.applyExifOrientation(source, map);
          return map;
        } catch (err) {
          map.release();
          return undefined;
        }
      } finally { await source.release(); }
    } catch (_) {
      return undefined;
    } finally {
      try { if (file) fs.closeSync(file); } catch (_) {}
    }
  }

  @State private importing: boolean = false;
  private importRevision: number = 0;
  private importOperation: number = 0;
  private exportAttempt?: ExportAttempt;
  @State private waitingForSaveGrant: boolean = false;
  private resumeSaveGrant?: () => void;
  private replacementUris: string[] = [];
  private replacementRecipe?: HomeRecipe;

  @State private batchItems: BatchPhotoState[] = [];
  @State private activeIndex: number = 0;
  @State private syncAll: boolean = true;
  @State private batchRevision: number = 0;
  @State private thumbRevision: number = 0;
  @State private overviewOpen: boolean = false;
  @State private syncSheetOpen: boolean = false;
  @State private syncSourceIndex: number = 0;
  private syncTargetIndices: number[] = [];
  @State private syncTargetDescription: string = '';
  @State private exportModalOpen: boolean = false;
  @State private exportModalState: string = 'confirm';
  private restageQuality: boolean = false;
  private closeAfterStaging: boolean = false;
  private readonly completedAlbumKeys: Map<number, string> = new Map<number, string>();
  @State private exportSummary: BatchExportSummary = {
    targetIndices: [], exportableIndices: [], skippedRawIndices: [], skippedUneditedIndices: [], skippedFailedIndices: []
  };
  @State private exportCurrentStep: number = 0;
  @State private exportTotalSteps: number = 0;
  @State private exportSavedCount: number = 0;
  private exportFailedIndices: number[] = [];
  @State private exportFailedCount: number = 0;
  @State private exportFailedNamesText: string = '';
  @State private exportCancelledRemaining: boolean = false;
  @State private exportCurrentId: string = '';
  @State private exportCurrentName: string = '';
  @State private exportCurrentStockLabel: string = '';
  @State private exportCurrentStage: string = '';
  @State private exportModalError: string = '';
  @State private pickerAppendMode: boolean = false;
  @State private pickerMaxCount: number = BATCH_MAX_PHOTOS;
  private batchSequence: number = 0;
  private readonly baseThumbs: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  private readonly lookThumbs: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  private thumbQueueGen: number = 0;
  private batchExportCancelled: boolean = false;
  private batchExportAttempt?: ExportAttempt;
  private stagePhotoId: string = '';
  private stageGeometryKey: string = 'full';
  private stagePreviewKey: string = '';
  private stageToneKey: string = '';
  private stageFramedKey: string = '';
  private readonly photoCache: Map<string, CachedPhotoEntry> = new Map<string, CachedPhotoEntry>();
  private readonly photoCacheLru: LruCacheIndex = new LruCacheIndex(
    BATCH_STAGE_CACHE_MAX_ITEMS, BATCH_STAGE_CACHE_MAX_BYTES
  );
  private readonly diskPreviewCache: Map<string, DiskCachedPhotoEntry> = new Map<string, DiskCachedPhotoEntry>();
  private readonly diskSpillInFlight: Set<string> = new Set<string>();
  private readonly deferredSpillReleases: Set<CachedPhotoEntry> = new Set<CachedPhotoEntry>();
  private diskCacheDirReady: boolean = false;
  private diskSpillUnavailable: boolean = false;
  private stageOriginalFromDisk: boolean = false;
  private diskCacheSeq: number = 0;
  private readonly borderOverlayCache: Map<string, image.PixelMap> = new Map<string, image.PixelMap>();
  private readonly borderOverlayLru: LruCacheIndex = new LruCacheIndex(
    BORDER_OVERLAY_CACHE_MAX_ITEMS, 64 * 1024 * 1024
  );
  private previousActiveIndex: number = -1;
  private browseDirection: BrowseDirection = 0;
  private recentPhotoId: string = '';
  private filmstripVisibleRange?: VisibleIndexRange;
  private overviewVisibleRange?: VisibleIndexRange;
  private readonly decodeInFlight: Map<string, Promise<boolean>> = new Map<string, Promise<boolean>>();
  private readonly decodeOperations: Map<string, number> = new Map<string, number>();
  private decodePhotoActive: number = 0;
  private decodeRawActive: number = 0;
  private renderPrecomputeActiveId: string = '';
  private renderPrecomputeTargetKey: string = '';
  private renderPrecomputeOperation: number = 0;
  private batchGpuPoolDirty: boolean = false;
  private renderPrecomputePromise?: Promise<boolean>;
  private readonly postProcessInFlight: Set<string> = new Set<string>();
  private preloadGen: number = 0;
  private preloadTimer: number = -1;
  private preloadPumpQueuedGen: number = -1;
  private activeHydrationGen: number = 0;
  private activeHydrationPhotoId: string = '';
  private activeHydrationTimer: number = -1;
  private activeHydrationBaseOp: number = 0;
  private activeHydrationDerivedOp: number = 0;
  private activeHydrationBasePromise?: Promise<boolean>;
  private activeHydrationDerivedPromise?: Promise<boolean>;
  private transientMessageTimer: number = -1;

  private isBatch(): boolean { return this.batchItems.length > 1; }
  private activeItem(): BatchPhotoState | undefined { return this.batchItems[this.activeIndex]; }
  private bumpBatch(): void { this.batchRevision++; }
  private hasStagePhoto(): boolean {
    return !!(this.input || this.original || this.croppedOriginal || this.preview || this.croppedPreview ||
      this.tonedFull || this.croppedToned || this.framed);
  }

  private extractRgbaBuffer(source: image.PixelMap): ArrayBuffer {
    const info = source.getImageInfoSync();
    const rgba = new ArrayBuffer(info.size.width * info.size.height * 4);
    source.readPixelsToBufferSync(rgba);
    straightPhotoPixels(rgba, info.alphaType === image.AlphaType.PREMUL);
    return rgba;
  }

  private clearTransientMessageTimer(): void {
    if (this.transientMessageTimer !== -1) {
      clearTimeout(this.transientMessageTimer);
      this.transientMessageTimer = -1;
    }
  }

  private showTransientMessage(text: string, durationMs: number = 2600): void {
    this.clearTransientMessageTimer();
    this.message = text;
    if (!text) return;
    this.transientMessageTimer = setTimeout(() => {
      this.transientMessageTimer = -1;
      if (this.editorActive && this.message === text) this.message = '';
    }, durationMs);
  }

  private setBatchSyncMode(nextSyncAll: boolean): void {
    if (this.syncAll === nextSyncAll) return;
    this.syncAll = nextSyncAll;
    this.bumpBatch();
    this.showTransientMessage(nextSyncAll
      ? '已切换为整组调整（曝光与裁切独立）'
      : '已切换为单张调整');
  }

  private pixelMapBytes(map: image.PixelMap | undefined, fallbackW: number, fallbackH: number): number {
    if (!map) return 0;
    try {
      const size = map.getImageInfoSync().size;
      return estimatePixelMapBytes(size.width, size.height);
    } catch (_) {
      return estimatePixelMapBytes(fallbackW, fallbackH);
    }
  }

  private estimateEntryBytes(entry: CachedPhotoEntry): number {
    return (entry.input ? entry.input.byteLength : 0) +
      this.pixelMapBytes(entry.original, entry.widthPx, entry.heightPx) +
      this.pixelMapBytes(entry.croppedOriginal, entry.widthPx, entry.heightPx) +
      this.pixelMapBytes(entry.preview, entry.widthPx, entry.heightPx) +
      this.pixelMapBytes(entry.croppedPreview, entry.widthPx, entry.heightPx) +
      this.pixelMapBytes(entry.tonedFull, entry.widthPx, entry.heightPx) +
      this.pixelMapBytes(entry.croppedToned, entry.widthPx, entry.heightPx) +
      this.pixelMapBytes(entry.framed, entry.widthPx, entry.heightPx);
  }

  private releaseCachedEntry(entry: CachedPhotoEntry): void {
    entry.framed?.release();
    entry.croppedToned?.release();
    entry.tonedFull?.release();
    entry.croppedPreview?.release();
    entry.preview?.release();
    entry.croppedOriginal?.release();
    entry.original?.release();
    entry.input = undefined;
  }

  private hasAnyCachedPixelMap(entry: CachedPhotoEntry): boolean {
    return !!(entry.original || entry.croppedOriginal || entry.preview || entry.croppedPreview ||
      entry.tonedFull || entry.croppedToned || entry.framed);
  }

  private compactCachedEntry(entry: CachedPhotoEntry, item: BatchPhotoState): boolean {
    const expected = this.expectedKeysForItem(item);
    const snapshot = this.snapshotForCachedEntry(entry);
    if (!isFinalLayerReady(item, snapshot, expected)) return false;

    const finalLayer = resolveFinalCacheLayer(expected);
    entry.input = undefined;
    if (finalLayer !== 'original' && entry.original) {
      entry.original.release();
      entry.original = undefined;
    }
    if (finalLayer !== 'croppedOriginal' && entry.croppedOriginal) {
      entry.croppedOriginal.release();
      entry.croppedOriginal = undefined;
      entry.croppedOriginalKey = '';
    }
    if (finalLayer !== 'preview' && entry.preview) {
      entry.preview.release();
      entry.preview = undefined;
      entry.previewKey = '';
    }
    if (finalLayer !== 'croppedPreview' && entry.croppedPreview) {
      entry.croppedPreview.release();
      entry.croppedPreview = undefined;
      entry.croppedPreviewKey = '';
    }
    if (finalLayer !== 'tonedFull' && entry.tonedFull) {
      entry.tonedFull.release();
      entry.tonedFull = undefined;
      entry.tonedFullKey = '';
    }
    if (finalLayer !== 'croppedToned' && entry.croppedToned) {
      entry.croppedToned.release();
      entry.croppedToned = undefined;
      entry.croppedTonedKey = '';
    }
    if (finalLayer !== 'framed' && entry.framed) {
      entry.framed.release();
      entry.framed = undefined;
      entry.framedKey = '';
    }
    entry.compacted = true;
    entry.estimatedBytes = this.estimateEntryBytes(entry);
    return true;
  }

  private countUncompactedPipelineEntries(): number {
    let count = this.decodeInFlight.size;
    this.photoCache.forEach((entry: CachedPhotoEntry) => {
      if (!entry.compacted) count++;
    });
    return count;
  }

  private currentPrecomputeOrderContext(): PrecomputeOrderContext {
    return this.overviewOpen
      ? { mode: 'overview', visibleRange: this.overviewVisibleRange }
      : { mode: 'editor', visibleRange: this.filmstripVisibleRange };
  }

  private updateFilmstripVisibleRange(start: number, end: number): void {
    if (this.filmstripVisibleRange &&
      this.filmstripVisibleRange.start === start &&
      this.filmstripVisibleRange.end === end) {
      return;
    }
    this.filmstripVisibleRange = { start, end };
    if (this.editorActive && this.isBatch() && !this.overviewOpen && this.preloadTimer === -1) {
      this.queueBatchPrecomputePump(this.preloadGen);
    }
  }

  private updateOverviewVisibleRange(start: number, end: number): void {
    if (this.overviewVisibleRange &&
      this.overviewVisibleRange.start === start &&
      this.overviewVisibleRange.end === end) {
      return;
    }
    this.overviewVisibleRange = { start, end };
    if (this.editorActive && this.isBatch() && this.overviewOpen && this.preloadTimer === -1) {
      this.queueBatchPrecomputePump(this.preloadGen);
    }
  }

  private setOverviewOpen(open: boolean): void {
    if (this.overviewOpen === open) return;
    this.overviewOpen = open;
    this.overviewVisibleRange = undefined;
    if (this.editorActive && this.isBatch() && this.preloadTimer === -1) {
      this.queueBatchPrecomputePump(this.preloadGen);
    }
  }

  private releaseOrDeferCachedEntry(id: string, entry: CachedPhotoEntry): void {
    if (this.diskSpillInFlight.has(id)) {
      this.deferredSpillReleases.add(entry);
      return;
    }
    this.releaseCachedEntry(entry);
  }

  private diskPreviewCacheDir(): string {
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    return ctx.cacheDir + '/batch-preview-cache';
  }

  private ensureDiskPreviewCacheDir(): string {
    const dir = this.diskPreviewCacheDir();
    if (!this.diskCacheDirReady) {
      try {
        fs.mkdirSync(dir, true);
      } catch (_) {}
      this.diskCacheDirReady = true;
    }
    return dir;
  }

  private unlinkQuiet(path: string): void {
    if (!path) return;
    try {
      fs.unlinkSync(path);
    } catch (_) {}
  }

  private removeDiskCacheEntry(id: string): void {
    const disk = this.diskPreviewCache.get(id);
    if (!disk) return;
    this.diskPreviewCache.delete(id);
    this.unlinkQuiet(disk.filePath);
  }

  private clearDiskPreviewCacheFiles(): void {
    this.diskSpillUnavailable = false;
    this.diskCacheDirReady = false;
    this.diskPreviewCache.forEach((disk: DiskCachedPhotoEntry) => {
      this.unlinkQuiet(disk.filePath);
    });
    this.diskPreviewCache.clear();
    try {
      const dir = this.diskPreviewCacheDir();
      const names = fs.listFileSync(dir);
      for (const name of names) {
        this.unlinkQuiet(dir + '/' + name);
      }
    } catch (_) {}
  }

  private snapshotForDiskEntry(disk: DiskCachedPhotoEntry): CachedPhotoKeysSnapshot {
    return {
      hasInput: false,
      hasOriginal: disk.finalLayer === 'original',
      originalFromDisk: disk.finalLayer === 'original' || disk.finalLayer === 'croppedOriginal',
      croppedOriginalKey: disk.finalLayer === 'croppedOriginal' ? disk.croppedOriginalKey : '',
      hasPreview: disk.finalLayer === 'preview',
      previewKey: disk.finalLayer === 'preview' ? disk.previewKey : '',
      croppedPreviewKey: disk.finalLayer === 'croppedPreview' ? disk.croppedPreviewKey : '',
      hasTonedFull: disk.finalLayer === 'tonedFull',
      tonedFullKey: disk.finalLayer === 'tonedFull' ? disk.tonedFullKey : '',
      croppedTonedKey: disk.finalLayer === 'croppedToned' ? disk.croppedTonedKey : '',
      hasFramed: disk.finalLayer === 'framed',
      framedKey: disk.finalLayer === 'framed' ? disk.framedKey : ''
    };
  }

  private extractFinalPixelMap(entry: CachedPhotoEntry, layer: FinalCacheLayer): image.PixelMap | undefined {
    switch (layer) {
      case 'framed':
        return entry.framed;
      case 'croppedToned':
        return entry.croppedToned;
      case 'tonedFull':
        return entry.tonedFull;
      case 'croppedPreview':
        return entry.croppedPreview;
      case 'preview':
        return entry.preview;
      case 'croppedOriginal':
        return entry.croppedOriginal;
      case 'original':
        return entry.original;
    }
  }

  private getHotRamNeighborIds(): Set<string> {
    const hot = new Set<string>();
    if (this.batchItems.length <= 1) return hot;
    const neighbors = directionalNeighborIndices(
      this.batchItems.length,
      this.activeIndex,
      this.browseDirection,
      BATCH_HOT_RAM_CACHE_COUNT,
      (index: number): boolean => this.batchItems[index].failedLoad,
      this.currentPrecomputeOrderContext()
    );
    for (const idx of neighbors) {
      const neighbor = this.batchItems[idx];
      if (neighbor) hot.add(neighbor.id);
    }
    return hot;
  }

  private async spillEntryToDisk(entry: CachedPhotoEntry, item: BatchPhotoState, gen: number): Promise<boolean> {
    const targetId = item.id;
    if (!entry.compacted || this.diskSpillInFlight.has(targetId) || this.stagePhotoId === targetId) return false;
    const expected = this.expectedKeysForItem(item);
    const snapshot = this.snapshotForCachedEntry(entry);
    if (!isFinalLayerReady(item, snapshot, expected)) return false;

    // Fast path: if an identical disk cache file already exists, simply release the RAM PixelMap.
    const existingDisk = this.diskPreviewCache.get(targetId);
    if (existingDisk && isFinalLayerReady(item, this.snapshotForDiskEntry(existingDisk), expected)) {
      if (this.photoCache.get(targetId) === entry) {
        this.photoCache.delete(targetId);
        this.photoCacheLru.remove(targetId);
        this.releaseCachedEntry(entry);
      }
      return true;
    }

    const finalLayer = resolveFinalCacheLayer(expected);
    const pixelMap = this.extractFinalPixelMap(entry, finalLayer);
    if (!pixelMap) return false;

    const dir = this.ensureDiskPreviewCacheDir();
    const filePath = dir + '/' + targetId + '-' + (++this.diskCacheSeq) + '.jpg';
    const started = Date.now();
    this.diskSpillInFlight.add(targetId);
    let file: fs.File | undefined;
    let packer: image.ImagePacker | undefined;
    let packed = false;
    let fileBytes = 0;
    try {
      packer = image.createImagePacker();
      file = fs.openSync(filePath, fs.OpenMode.CREATE | fs.OpenMode.TRUNC | fs.OpenMode.READ_WRITE);
      await packer.packToFile(pixelMap, file.fd, { format: 'image/jpeg', quality: 92 });
      try {
        fileBytes = fs.statSync(file.fd).size;
      } catch (_) {}
      packed = true;
    } catch (_) {
      packed = false;
    } finally {
      try { if (packer) await packer.release(); } catch (_) {}
      try { if (file) fs.closeSync(file); } catch (_) {}
      this.diskSpillInFlight.delete(targetId);
      if (this.deferredSpillReleases.has(entry)) {
        this.deferredSpillReleases.delete(entry);
        this.releaseCachedEntry(entry);
        this.unlinkQuiet(filePath);
        if (gen === this.preloadGen) this.queueBatchPrecomputePump(gen);
        return false;
      }
    }

    if (!packed) {
      this.unlinkQuiet(filePath);
      if (this.photoCache.get(targetId) === entry) {
        this.diskSpillUnavailable = true;
        AppLog.record('precompute disk spill unavailable; retaining hot previews in RAM');
        this.queueBatchPrecomputePump(this.preloadGen);
      }
      return false;
    }

    const liveItem = this.batchItems.find((e: BatchPhotoState) => e.id === targetId);
    const stillValid = this.editorActive && !!liveItem &&
      isFinalLayerReady(liveItem, this.snapshotForCachedEntry(entry), this.expectedKeysForItem(liveItem));
    if (!stillValid) {
      this.unlinkQuiet(filePath);
      if (gen === this.preloadGen) this.queueBatchPrecomputePump(gen);
      return false;
    }

    const prevDisk = this.diskPreviewCache.get(targetId);
    if (prevDisk && prevDisk.filePath !== filePath) {
      this.unlinkQuiet(prevDisk.filePath);
    }
    this.diskPreviewCache.set(targetId, {
      id: entry.id,
      uri: entry.uri,
      linear: entry.linear,
      widthPx: entry.widthPx,
      heightPx: entry.heightPx,
      rawRotation: entry.rawRotation,
      warning: entry.warning,
      finalLayer,
      croppedOriginalKey: entry.croppedOriginalKey,
      previewKey: entry.previewKey,
      croppedPreviewKey: entry.croppedPreviewKey,
      tonedFullKey: entry.tonedFullKey,
      croppedTonedKey: entry.croppedTonedKey,
      framedKey: entry.framedKey,
      filePath,
      fileBytes
    });

    const hotIds = this.getHotRamNeighborIds();
    if (this.photoCache.get(targetId) === entry && !hotIds.has(targetId) && this.stagePhotoId !== targetId) {
      this.photoCache.delete(targetId);
      this.photoCacheLru.remove(targetId);
      this.releaseCachedEntry(entry);
    }
    AppLog.record('precompute spill id=' + targetId + ' layer=' + finalLayer +
      ' kb=' + Math.round(fileBytes / 1024) + ' ramItems=' + this.photoCache.size +
      ' diskItems=' + this.diskPreviewCache.size + ' ms=' + (Date.now() - started));
    if (gen === this.preloadGen) this.queueBatchPrecomputePump(gen);
    return true;
  }

  private spillColdEntriesToDisk(gen: number): boolean {
    if (this.diskSpillUnavailable) return false;
    const hotIds = this.getHotRamNeighborIds();
    let startedSpill = false;
    const coldIds: string[] = [];
    this.photoCache.forEach((entry: CachedPhotoEntry, id: string) => {
      if (id === this.stagePhotoId || hotIds.has(id) || this.diskSpillInFlight.has(id)) return;
      if (entry.compacted) coldIds.push(id);
    });
    for (const id of coldIds) {
      const entry = this.photoCache.get(id);
      const item = this.batchItems.find((e: BatchPhotoState) => e.id === id);
      if (!entry || !item) continue;
      const expected = this.expectedKeysForItem(item);
      if (!isFinalLayerReady(item, this.snapshotForCachedEntry(entry), expected)) continue;
      // If identical disk entry already exists, drop RAM synchronously; otherwise spill async (1 at a time).
      const existingDisk = this.diskPreviewCache.get(id);
      if (existingDisk && isFinalLayerReady(item, this.snapshotForDiskEntry(existingDisk), expected)) {
        this.photoCache.delete(id);
        this.photoCacheLru.remove(id);
        this.releaseCachedEntry(entry);
        continue;
      }
      if (!startedSpill && this.diskSpillInFlight.size === 0) {
        startedSpill = true;
        void this.spillEntryToDisk(entry, item, gen);
      }
    }
    return startedSpill;
  }

  private async loadDiskCachedEntry(disk: DiskCachedPhotoEntry): Promise<CachedPhotoEntry | undefined> {
    let file: fs.File | undefined;
    let source: image.ImageSource | undefined;
    try {
      file = fs.openSync(disk.filePath, fs.OpenMode.READ_ONLY);
      source = image.createImageSource(file.fd);
      const pixelMap = await source.createPixelMap({
        desiredPixelFormat: image.PixelMapFormat.RGBA_8888
      });
      const entry: CachedPhotoEntry = {
        id: disk.id,
        uri: disk.uri,
        linear: disk.linear,
        widthPx: disk.widthPx,
        heightPx: disk.heightPx,
        rawRotation: disk.rawRotation,
        warning: disk.warning,
        croppedOriginalKey: '',
        previewKey: '',
        croppedPreviewKey: '',
        tonedFullKey: '',
        croppedTonedKey: '',
        framedKey: '',
        compacted: true,
        estimatedBytes: 0
      };
      switch (disk.finalLayer) {
        case 'framed':
          entry.framed = pixelMap;
          entry.framedKey = disk.framedKey;
          break;
        case 'croppedToned':
          entry.croppedToned = pixelMap;
          entry.croppedTonedKey = disk.croppedTonedKey;
          break;
        case 'tonedFull':
          entry.tonedFull = pixelMap;
          entry.tonedFullKey = disk.tonedFullKey;
          break;
        case 'croppedPreview':
          entry.croppedPreview = pixelMap;
          entry.croppedPreviewKey = disk.croppedPreviewKey;
          break;
        case 'preview':
          entry.preview = pixelMap;
          entry.previewKey = disk.previewKey;
          break;
        case 'croppedOriginal':
          entry.originalFromDisk = true;
          entry.croppedOriginal = pixelMap;
          entry.croppedOriginalKey = disk.croppedOriginalKey;
          break;
        case 'original':
          entry.originalFromDisk = true;
          entry.original = pixelMap;
          break;
      }
      entry.estimatedBytes = this.estimateEntryBytes(entry);
      return entry;
    } catch (_) {
      return undefined;
    } finally {
      try { if (source) await source.release(); } catch (_) {}
      try { if (file) fs.closeSync(file); } catch (_) {}
    }
  }

  private buildProtectedCachePins(extraPinId?: string, includeWindow: boolean = false): Set<string> {
    const pins = new Set<string>();
    if (this.stagePhotoId) pins.add(this.stagePhotoId);
    if (extraPinId) pins.add(extraPinId);
    if (this.renderPrecomputeActiveId) pins.add(this.renderPrecomputeActiveId);
    this.postProcessInFlight.forEach((id: string) => pins.add(id));
    this.diskSpillInFlight.forEach((id: string) => pins.add(id));
    if (includeWindow && this.batchItems.length > 1) {
      const neighbors = directionalNeighborIndices(
        this.batchItems.length,
        this.activeIndex,
        this.browseDirection,
        BATCH_HOT_PIN_WINDOW,
        (index: number): boolean => this.batchItems[index].failedLoad,
        this.currentPrecomputeOrderContext()
      );
      for (const idx of neighbors) {
        const neighbor = this.batchItems[idx];
        if (neighbor) pins.add(neighbor.id);
      }
    }
    return pins;
  }

  private evictPhotoCacheIfNeeded(pinnedId?: string): void {
    const pins = this.buildProtectedCachePins(pinnedId, true);
    const victims = this.photoCacheLru.evictableIdsWithPins(pins);
    for (const id of victims) {
      this.photoCacheLru.remove(id);
      const victim = this.photoCache.get(id);
      if (victim) {
        this.photoCache.delete(id);
        this.releaseOrDeferCachedEntry(id, victim);
      }
    }
  }

  private canAdmitPrecomputeDecode(targetId: string, isRawSlot: boolean): boolean {
    const maxUncompacted = isRawSlot ? BATCH_PRECOMPUTE_RAW_MAX_UNCOMPACTED : BATCH_PRECOMPUTE_MAX_UNCOMPACTED;
    if (this.countUncompactedPipelineEntries() >= maxUncompacted) return false;
    const existing = this.photoCache.get(targetId);
    if (existing && existing.input && existing.original) return true;
    const estimatedNextBytes = isRawSlot ? 32 * 1024 * 1024 : 16 * 1024 * 1024;
    const extraItems = existing ? 0 : 1;
    const softByteLimit = Math.floor(BATCH_STAGE_CACHE_MAX_BYTES * 0.9);
    if (this.photoCacheLru.size() + extraItems <= BATCH_STAGE_CACHE_MAX_ITEMS &&
      this.photoCacheLru.totalBytes() + estimatedNextBytes <= softByteLimit) {
      return true;
    }
    const protectedPins = this.buildProtectedCachePins(targetId, true);
    const victims = this.photoCacheLru.evictableIdsWithPins(protectedPins, extraItems, estimatedNextBytes);
    for (const id of victims) {
      this.photoCacheLru.remove(id);
      const victim = this.photoCache.get(id);
      if (victim) {
        this.photoCache.delete(id);
        this.releaseOrDeferCachedEntry(id, victim);
      }
    }
    return this.photoCacheLru.size() + extraItems <= BATCH_STAGE_CACHE_MAX_ITEMS &&
      this.photoCacheLru.totalBytes() + estimatedNextBytes <= BATCH_STAGE_CACHE_MAX_BYTES;
  }

  private removePhotoCacheEntry(id: string): void {
    this.removeDiskCacheEntry(id);
    this.photoCacheLru.remove(id);
    const entry = this.photoCache.get(id);
    if (entry) {
      this.photoCache.delete(id);
      this.releaseOrDeferCachedEntry(id, entry);
    }
  }

  private invalidateCachedDerived(id: string, dropPreview: boolean, dropFramed: boolean,
    dropCrop: boolean = false, dropTone: boolean = false): void {
    const disk = this.diskPreviewCache.get(id);
    if (disk) {
      const invalidateDisk =
        (disk.finalLayer === 'framed' && (dropFramed || dropPreview || dropCrop || dropTone)) ||
        (disk.finalLayer === 'croppedToned' && (dropCrop || dropTone || dropPreview)) ||
        (disk.finalLayer === 'tonedFull' && (dropTone || dropPreview)) ||
        (disk.finalLayer === 'croppedPreview' && (dropCrop || dropPreview)) ||
        (disk.finalLayer === 'preview' && dropPreview) ||
        (disk.finalLayer === 'croppedOriginal' && dropCrop);
      if (invalidateDisk) {
        this.removeDiskCacheEntry(id);
      }
    }
    const entry = this.photoCache.get(id);
    if (!entry) return;
    if (this.diskSpillInFlight.has(id)) {
      this.photoCacheLru.remove(id);
      this.photoCache.delete(id);
      this.deferredSpillReleases.add(entry);
      return;
    }
    if (dropCrop) {
      entry.croppedOriginal?.release();
      entry.croppedOriginal = undefined;
      entry.croppedOriginalKey = '';
      entry.croppedPreview?.release();
      entry.croppedPreview = undefined;
      entry.croppedPreviewKey = '';
      entry.croppedToned?.release();
      entry.croppedToned = undefined;
      entry.croppedTonedKey = '';
    }
    if (dropPreview) {
      entry.preview?.release();
      entry.preview = undefined;
      entry.previewKey = '';
      entry.croppedPreview?.release();
      entry.croppedPreview = undefined;
      entry.croppedPreviewKey = '';
    }
    if (dropTone || dropPreview) {
      entry.tonedFull?.release();
      entry.tonedFull = undefined;
      entry.tonedFullKey = '';
      entry.croppedToned?.release();
      entry.croppedToned = undefined;
      entry.croppedTonedKey = '';
    }
    if (dropFramed || dropPreview || dropCrop || dropTone) {
      entry.framed?.release();
      entry.framed = undefined;
      entry.framedKey = '';
    }
    const liveItem = this.batchItems.find((e: BatchPhotoState) => e.id === id);
    const cannotReuseWithoutRedecode = !entry.input && (
      !this.hasAnyCachedPixelMap(entry) ||
      !liveItem ||
      !evaluatePhotoCacheReadiness(
        liveItem,
        this.snapshotForCachedEntry(entry),
        this.expectedKeysForItem(liveItem)
      ).decoded
    );
    if (cannotReuseWithoutRedecode) {
      this.photoCacheLru.remove(id);
      this.photoCache.delete(id);
      this.releaseCachedEntry(entry);
      return;
    }
    entry.compacted = false;
    entry.estimatedBytes = this.estimateEntryBytes(entry);
    this.photoCacheLru.updateBytes(id, entry.estimatedBytes);
  }

  private evictAllInactivePhotoCache(): void {
    this.photoCache.forEach((entry: CachedPhotoEntry, id: string) => {
      this.releaseOrDeferCachedEntry(id, entry);
    });
    this.photoCache.clear();
    this.photoCacheLru.clear();
  }

  private clearAllPhotoCache(): void {
    this.cancelBatchPreload();
    this.evictAllInactivePhotoCache();
    this.clearDiskPreviewCacheFiles();
  }

  private async getOrLoadBorderOverlay(border: FrameBorder): Promise<image.PixelMap | undefined> {
    if (!border.id || !border.width) return undefined;
    const cached = this.borderOverlayCache.get(border.id);
    if (cached) {
      this.borderOverlayLru.touch(border.id, estimatePixelMapBytes(border.width, border.height));
      return cached;
    }
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const loaded = await loadBorderOverlay(ctx.resourceManager, border);
    if (!loaded) return undefined;
    if (!this.editorActive) {
      loaded.release();
      return undefined;
    }
    const existing = this.borderOverlayCache.get(border.id);
    if (existing) {
      loaded.release();
      this.borderOverlayLru.touch(border.id, estimatePixelMapBytes(border.width, border.height));
      return existing;
    }
    this.borderOverlayCache.set(border.id, loaded);
    this.borderOverlayLru.touch(border.id, estimatePixelMapBytes(border.width, border.height));
    const victims = this.borderOverlayLru.evictableIds(this.borderId || border.id);
    for (const id of victims) {
      if (id === border.id || id === this.borderId) continue;
      this.borderOverlayLru.remove(id);
      const old = this.borderOverlayCache.get(id);
      if (old) {
        this.borderOverlayCache.delete(id);
        old.release();
      }
    }
    return loaded;
  }

  private clearBorderOverlayCache(): void {
    this.borderOverlay = undefined;
    this.borderOverlayCache.forEach((overlay: image.PixelMap) => overlay.release());
    this.borderOverlayCache.clear();
    this.borderOverlayLru.clear();
  }

  private buildCurrentStageEntry(): CachedPhotoEntry | undefined {
    if (!this.stagePhotoId || !this.hasStagePhoto()) return undefined;
    const item = this.batchItems.find((entry: BatchPhotoState) => entry.id === this.stagePhotoId);
    if (!item) return undefined;
    const validPreviewKey = ((this.preview || this.croppedPreview) && this.goodFilm && this.goodPaper)
      ? renderCacheKey(this.goodFilm, this.goodPaper, this.goodValues)
      : '';
    const validToneKey = ((this.tonedFull || this.croppedToned) && this.stageToneKey) ? this.stageToneKey : '';
    const geomKey = geometryCacheKey(this.geometry);
    const entry: CachedPhotoEntry = {
      id: this.stagePhotoId,
      uri: this.sourceUri,
      input: this.input,
      linear: this.linear,
      widthPx: this.widthPx,
      heightPx: this.heightPx,
      rawRotation: this.rawRotation,
      warning: item.warning,
      original: this.original,
      originalFromDisk: this.stageOriginalFromDisk,
      croppedOriginal: this.croppedOriginal,
      croppedOriginalKey: this.croppedOriginal ? geomKey : '',
      preview: validPreviewKey ? this.preview : undefined,
      previewKey: validPreviewKey && this.preview ? validPreviewKey : '',
      croppedPreview: validPreviewKey && this.croppedPreview ? this.croppedPreview : undefined,
      croppedPreviewKey: validPreviewKey && this.croppedPreview ? (validPreviewKey + '|' + geomKey) : '',
      tonedFull: validToneKey ? this.tonedFull : undefined,
      tonedFullKey: validToneKey && this.tonedFull ? validToneKey : '',
      croppedToned: validToneKey && this.croppedToned ? this.croppedToned : undefined,
      croppedTonedKey: validToneKey && this.croppedToned ? (validToneKey + '|' + geomKey) : '',
      framed: this.framed,
      framedKey: this.framed ? this.stageFramedKey : '',
      compacted: !this.input,
      estimatedBytes: 0
    };
    if (!validPreviewKey) {
      this.preview?.release();
      this.croppedPreview?.release();
    }
    if (!validToneKey) {
      this.tonedFull?.release();
      this.croppedToned?.release();
    }
    entry.estimatedBytes = this.estimateEntryBytes(entry);
    return entry;
  }

  private cancelActiveDerivedHydration(): void {
    if (this.activeHydrationDerivedOp) {
      nativeEngine.cancelOperation(this.activeHydrationDerivedOp);
      this.activeHydrationDerivedOp = 0;
    }
    this.activeHydrationDerivedPromise = undefined;
  }

  private cancelActiveHydration(): void {
    this.activeHydrationGen++;
    this.activeHydrationPhotoId = '';
    if (this.activeHydrationTimer !== -1) {
      clearTimeout(this.activeHydrationTimer);
      this.activeHydrationTimer = -1;
    }
    if (this.activeHydrationBaseOp) {
      nativeEngine.cancelOperation(this.activeHydrationBaseOp);
      this.activeHydrationBaseOp = 0;
    }
    this.cancelActiveDerivedHydration();
    this.activeHydrationBasePromise = undefined;
  }

  private scheduleSilentActiveHydration(delayMs: number = 60): void {
    if (this.activeHydrationTimer !== -1) {
      clearTimeout(this.activeHydrationTimer);
      this.activeHydrationTimer = -1;
    }
    const targetId = this.stagePhotoId;
    if (!targetId || !this.editorActive) return;
    const gen = this.activeHydrationGen;
    this.activeHydrationTimer = setTimeout(() => {
      this.activeHydrationTimer = -1;
      if (gen !== this.activeHydrationGen || !this.editorActive || this.stagePhotoId !== targetId) return;
      const needDerived = this.tab === BORDER_TAB || this.tab === ADJUST_TAB;
      void this.ensureActiveStageHydrated({
        needInput: true,
        needOriginal: true,
        needPreview: needDerived && this.hasMaterials(),
        needTone: this.tab === BORDER_TAB && hasToneAdjustments(this.tone)
      }, true);
    }, delayMs);
  }

  private async ensureActiveStageHydrated(need: HydrationNeed, silent: boolean = false): Promise<boolean> {
    const targetId = this.stagePhotoId;
    const item = this.activeItem();
    if (!targetId || !item || item.id !== targetId || !this.editorActive) return false;
    const gen = this.activeHydrationGen;
    const isAlive = (): boolean => this.editorActive && gen === this.activeHydrationGen && this.stagePhotoId === targetId;

    const wantInput = need.needInput === true || need.needPreview === true;
    const wantOriginal = need.needOriginal === true || wantInput || need.needTone === true;

    // A disk JPEG can be displayed immediately, but editing must use the source.
    if (wantInput && !this.input && this.original && !this.stageOriginalFromDisk &&
      !this.linear && this.rawRotation === 0) {
      try {
        this.input = this.extractRgbaBuffer(this.original);
      } catch (_) {}
    }

    // Phase A: Hydrate input + original (+ croppedOriginal).
    if ((wantInput && !this.input) || (wantOriginal && (!this.original || this.stageOriginalFromDisk))) {
      if (this.activeHydrationPhotoId === targetId && this.activeHydrationBasePromise) {
        await this.activeHydrationBasePromise;
      } else {
        this.activeHydrationPhotoId = targetId;
        const targetUri = item.uri;
        const knownPhoto = isKnownPhotoFilename(item.name);
        const knownRaw = isKnownRawFilename(item.name);
        const cacheDir = (this.getUIContext().getHostContext() as common.UIAbilityContext).cacheDir;
        const priority = silent ? taskpool.Priority.MEDIUM : taskpool.Priority.HIGH;
        const started = Date.now();
        const basePromise = Promise.resolve().then(async (): Promise<boolean> => {
          let file: fs.File | undefined;
          let operation = 0;
          let raw = false;
          try {
            if (!isAlive()) return false;
            file = fs.openSync(targetUri, fs.OpenMode.READ_ONLY);
            let frame: RawFrame;
            let rotation = 0;
            if (knownPhoto) {
              frame = await this.readPhoto(file.fd, true, () => !isAlive());
            } else {
              operation = nativeEngine.beginOperation();
              this.activeHydrationBaseOp = operation;
              try {
                frame = await taskpool.execute(
                  new taskpool.Task(decodeRaw, file.fd, cacheDir, operation), priority
                ) as RawFrame;
                raw = true;
              } catch (err) {
                if (!isAlive()) return false;
                if (knownRaw) return false;
                frame = await this.readPhoto(file.fd, true, () => !isAlive());
              }
            }
            if (!isAlive()) return false;
            if (raw && frame.displayPixels) {
              rotation = await rawPreviewRotation(file.fd, frame.displayPixels, frame.width, frame.height);
            }
            if (!isAlive()) return false;
            const buf = frame.displayPixels ?? frame.pixels;
            if (raw && !frame.displayPixels) return false;
            const restoredOriginal = orientedPixelMap(buf, frame.width, frame.height, rotation);
            if (!isAlive()) {
              restoredOriginal.release();
              return false;
            }
            let restoredCropped: image.PixelMap | undefined;
            if (this.hasGeometry() && (!this.croppedOriginal || this.stageOriginalFromDisk)) {
              try {
                restoredCropped = editedPhoto(restoredOriginal, this.geometry);
              } catch (_) {
                restoredCropped = undefined;
              }
            }
            if (!isAlive()) {
              restoredCropped?.release();
              restoredOriginal.release();
              return false;
            }
            if (!this.input) this.input = frame.pixels;
            if (this.stageOriginalFromDisk) {
              const diskOriginal = this.original;
              const diskCropped = this.croppedOriginal;
              this.original = restoredOriginal;
              this.croppedOriginal = restoredCropped;
              this.stageOriginalFromDisk = false;
              diskOriginal?.release();
              diskCropped?.release();
            } else {
              if (!this.original) this.original = restoredOriginal;
              else restoredOriginal.release();
              if (!this.croppedOriginal) this.croppedOriginal = restoredCropped;
              else restoredCropped?.release();
            }
            if (!this.baseThumbs.has(targetId) && this.original) {
              const thumb = this.scaleThumbFromPixelMap(this.original, 200);
              if (thumb) this.setThumb(this.baseThumbs, targetId, thumb);
            }
            if (!this.hasMaterials() && !hasToneAdjustments(this.tone)) {
              this.borderSourceRevision++;
            }
            AppLog.record('hydrate base id=' + targetId + ' raw=' + raw + ' ms=' + (Date.now() - started));
            return true;
          } catch (_) {
            return false;
          } finally {
            try { if (file) fs.closeSync(file); } catch (_) {}
            if (operation) {
              nativeEngine.endOperation(operation);
              if (this.activeHydrationBaseOp === operation) this.activeHydrationBaseOp = 0;
            }
            if (gen === this.activeHydrationGen && this.activeHydrationPhotoId === targetId) {
              this.activeHydrationBasePromise = undefined;
            }
            if (this.editorActive && this.isBatch() && this.preloadTimer === -1) {
              this.queueBatchPrecomputePump(this.preloadGen);
            }
          }
        });
        this.activeHydrationBasePromise = basePromise;
        await basePromise;
      }
      if (!isAlive()) return false;
    }

    if (wantOriginal && this.stageOriginalFromDisk) return false;

    if (wantOriginal && this.original && this.hasGeometry() && !this.croppedOriginal) {
      try {
        this.croppedOriginal = editedPhoto(this.original, this.geometry);
      } catch (_) {}
    }

    // Phase B & C: Hydrate preview and/or tonedFull if compacted away.
    const wantPreview = need.needPreview === true && this.hasMaterials() && !this.preview;
    const wantTone = need.needTone === true && hasToneAdjustments(this.tone) && !this.tonedFull;
    if ((wantPreview || wantTone) && this.assets) {
      if (this.activeHydrationPhotoId === targetId && this.activeHydrationDerivedPromise) {
        await this.activeHydrationDerivedPromise;
      } else {
        this.activeHydrationPhotoId = targetId;
        const priority = silent ? taskpool.Priority.MEDIUM : taskpool.Priority.HIGH;
        const derivedPromise: Promise<boolean> = Promise.resolve().then(async (): Promise<boolean> => {
          const isCurrent = (): boolean => isAlive() && this.activeHydrationDerivedPromise === derivedPromise;
          let operation = 0;
          try {
            if (!isCurrent()) return false;
            if (this.hasMaterials() && !this.preview && this.input && this.assets) {
              const renderVersion = this.version;
              const renderFilm = this.goodFilm || this.film;
              const renderPaper = this.goodPaper || this.paper;
              const renderVals = this.goodFilm ? this.goodValues.slice() : this.values.slice();
              const wantRenderKey = renderCacheKey(renderFilm, renderPaper, renderVals);
              const inputCopy = this.input.slice(0);
              const params = this.paramsFor(renderFilm, renderPaper, this.linear, renderVals);
              operation = nativeEngine.beginOperation();
              this.activeHydrationDerivedOp = operation;
              const noTone: number[] = [];
              const task = new taskpool.Task(
                renderPixels,
                this.assets,
                inputCopy,
                this.widthPx,
                this.heightPx,
                params,
                this.linear,
                this.rawRotation,
                fullPhoto(),
                operation,
                true,
                noTone,
                false
              );
              task.setTransferList([inputCopy]);
              const nextPreview = await taskpool.execute(task, priority) as image.PixelMap;
              const currentRenderKey = this.hasMaterials()
                ? renderCacheKey(
                  this.goodFilm || this.film,
                  this.goodPaper || this.paper,
                  this.goodFilm ? this.goodValues : this.values
                )
                : '';
              if (!isCurrent() || this.preview || this.rendering || renderVersion !== this.version ||
                currentRenderKey !== wantRenderKey) {
                nextPreview.release();
                return false;
              }
              let nextCroppedPreview: image.PixelMap | undefined;
              if (this.hasGeometry() && !this.croppedPreview) {
                try { nextCroppedPreview = editedPhoto(nextPreview, this.geometry); } catch (_) {}
              }
              if (!isCurrent() || this.preview || this.rendering || renderVersion !== this.version) {
                nextCroppedPreview?.release();
                nextPreview.release();
                return false;
              }
              this.preview = nextPreview;
              this.stagePreviewKey = wantRenderKey;
              if (!this.croppedPreview && nextCroppedPreview) {
                this.croppedPreview = nextCroppedPreview;
              } else {
                nextCroppedPreview?.release();
              }
              this.borderSourceRevision++;
            }
            if (wantTone && hasToneAdjustments(this.tone) && !this.tonedFull) {
              const toneSource = this.untonedFull();
              if (toneSource) {
                const version = this.toneVersion;
                const sentTone = this.tone.slice();
                const sentToneKey = toneCacheKey(sentTone);
                const baseKey = this.preview && this.stagePreviewKey ? this.stagePreviewKey : 'orig';
                const nextToned = await this.renderToneOnPixelMap(toneSource, sentTone, priority);
                const currentBaseKey = this.preview && this.stagePreviewKey ? this.stagePreviewKey : 'orig';
                if (!isCurrent() || this.tonedFull || this.toneRendering || version !== this.toneVersion ||
                  !hasToneAdjustments(this.tone) || toneCacheKey(this.tone) !== sentToneKey ||
                  currentBaseKey !== baseKey || this.untonedFull() !== toneSource) {
                  nextToned.release();
                  return false;
                }
                let nextCroppedToned: image.PixelMap | undefined;
                if (this.hasGeometry() && !this.croppedToned) {
                  try { nextCroppedToned = editedPhoto(nextToned, this.geometry); } catch (_) {}
                }
                if (!isCurrent() || this.tonedFull || this.toneRendering || version !== this.toneVersion ||
                  !hasToneAdjustments(this.tone) || toneCacheKey(this.tone) !== sentToneKey) {
                  nextCroppedToned?.release();
                  nextToned.release();
                  return false;
                }
                this.tonedFull = nextToned;
                this.stageToneKey = tonedCacheKey(baseKey, toneCacheKey(sentTone));
                if (!this.croppedToned && nextCroppedToned) {
                  this.croppedToned = nextCroppedToned;
                } else {
                  nextCroppedToned?.release();
                }
                this.borderSourceRevision++;
              }
            }
            return true;
          } catch (_) {
            return false;
          } finally {
            if (operation) {
              nativeEngine.endOperation(operation);
              if (this.activeHydrationDerivedOp === operation) this.activeHydrationDerivedOp = 0;
            }
            if (this.activeHydrationDerivedPromise === derivedPromise) {
              this.activeHydrationDerivedPromise = undefined;
            }
            if (this.editorActive && this.isBatch() && this.preloadTimer === -1) {
              this.queueBatchPrecomputePump(this.preloadGen);
            }
          }
        });
        this.activeHydrationDerivedPromise = derivedPromise;
        await derivedPromise;
      }
      if (!isAlive()) return false;
    }

    if (wantInput && !this.input) return false;
    if (wantOriginal && !this.original) return false;
    if (need.needPreview === true && this.hasMaterials() && !this.preview) return false;
    if (need.needTone === true && hasToneAdjustments(this.tone) && !this.tonedFull) return false;
    return true;
  }

  private stashEntryIntoCache(entry: CachedPhotoEntry | undefined, pinnedId?: string): void {
    if (!entry) return;
    const prev = this.photoCache.get(entry.id);
    if (prev && prev !== entry) this.releaseOrDeferCachedEntry(entry.id, prev);
    this.photoCache.set(entry.id, entry);
    this.photoCacheLru.touch(entry.id, entry.estimatedBytes);
    if (entry.compacted) {
      this.spillColdEntriesToDisk(this.preloadGen);
    }
    this.evictPhotoCacheIfNeeded(pinnedId ?? entry.id);
  }

  private detachStageWithoutRelease(): void {
    this.stagePhotoId = '';
    this.stageOriginalFromDisk = false;
    this.stageGeometryKey = 'full';
    this.stagePreviewKey = '';
    this.stageToneKey = '';
    this.stageFramedKey = '';
    this.original = undefined;
    this.preview = undefined;
    this.croppedOriginal = undefined;
    this.croppedPreview = undefined;
    this.tonedFull = undefined;
    this.croppedToned = undefined;
    this.framed = undefined;
    this.borderOverlay = undefined;
    this.input = undefined;
  }

  private cancelBatchPreload(keepId?: string): void {
    this.preloadGen++;
    this.preloadPumpQueuedGen = -1;
    if (this.preloadTimer !== -1) {
      clearTimeout(this.preloadTimer);
      this.preloadTimer = -1;
    }
    const cancelDecodeIds: string[] = [];
    this.decodeOperations.forEach((op: number, id: string) => {
      if (!keepId || id !== keepId) {
        nativeEngine.cancelOperation(op);
        cancelDecodeIds.push(id);
      }
    });
    for (const id of cancelDecodeIds) {
      this.decodeOperations.delete(id);
    }
    if (this.renderPrecomputeOperation && (!keepId || this.renderPrecomputeActiveId !== keepId)) {
      nativeEngine.cancelOperation(this.renderPrecomputeOperation);
      this.renderPrecomputeOperation = 0;
    }
  }

  private queueBatchPrecomputePump(gen: number): void {
    if (gen !== this.preloadGen || this.preloadPumpQueuedGen === gen) return;
    this.preloadPumpQueuedGen = gen;
    Promise.resolve().then(() => {
      if (this.preloadPumpQueuedGen === gen) this.preloadPumpQueuedGen = -1;
      this.pumpBatchPrecompute(gen);
    });
  }

  private scheduleBatchPreload(delayMs: number = 120): void {
    if (this.preloadTimer !== -1) {
      clearTimeout(this.preloadTimer);
      this.preloadTimer = -1;
    }
    if (!this.editorActive || !this.isBatch() || this.exportModalOpen || !!this.exportAttempt ||
      this.cropOpen || this.framingOpen || this.choosingPhoto) {
      return;
    }
    const gen = ++this.preloadGen;
    this.preloadTimer = setTimeout(() => {
      this.preloadTimer = -1;
      this.pumpBatchPrecompute(gen);
    }, delayMs);
  }

  private expectedKeysForItem(item: BatchPhotoState): ExpectedPhotoCacheKeys {
    const hasMat = hasBatchMaterials(item);
    const borderFilmName = this.borderFilm(hasMat ? item.film : '');
    return computeExpectedCacheKeys(item, toneCacheKey(item.tone), borderFilmName);
  }

  private snapshotForCachedEntry(entry: CachedPhotoEntry): CachedPhotoKeysSnapshot {
    return {
      hasInput: !!entry.input,
      hasOriginal: !!entry.original,
      originalFromDisk: entry.originalFromDisk === true,
      croppedOriginalKey: entry.croppedOriginal ? entry.croppedOriginalKey : '',
      hasPreview: !!entry.preview,
      previewKey: entry.preview ? entry.previewKey : '',
      croppedPreviewKey: entry.croppedPreview ? entry.croppedPreviewKey : '',
      hasTonedFull: !!entry.tonedFull,
      tonedFullKey: entry.tonedFull ? entry.tonedFullKey : '',
      croppedTonedKey: entry.croppedToned ? entry.croppedTonedKey : '',
      hasFramed: !!entry.framed,
      framedKey: entry.framed ? entry.framedKey : ''
    };
  }

  private applyPendingCropIfNeeded(item: BatchPhotoState, widthPx: number, heightPx: number,
    rawRotation: number): boolean {
    if (item.pendingCropRatio.length === 0 || widthPx <= 0 || heightPx <= 0) return false;
    const totalRotation = (rawRotation + item.geometry.angle) % 360;
    const sideways = totalRotation % 180 !== 0;
    const aspect = sideways ? heightPx / widthPx : widthPx / heightPx;
    const baseGeom: PhotoGeometry = {
      angle: item.geometry.angle, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1
    };
    item.geometry = selectRatio(baseGeom, item.pendingCropRatio, aspect);
    item.pendingCropRatio = '';
    return true;
  }

  private updatePrecomputedLookThumb(item: BatchPhotoState, entry: CachedPhotoEntry,
    expected: ExpectedPhotoCacheKeys): void {
    const hasEffect = hasBatchMaterials(item) || hasBatchTone(item) ||
      item.borderId.length > 0 || expected.geometryKey !== 'full';
    if (!hasEffect) {
      this.invalidateLookThumb(item.id);
      return;
    }
    const source = entry.framed ?? entry.croppedToned ?? entry.tonedFull ??
      entry.croppedPreview ?? entry.preview ?? entry.croppedOriginal ?? entry.original;
    if (!source) return;
    const scaled = this.scaleThumbFromPixelMap(source, 200);
    if (scaled) this.setThumb(this.lookThumbs, item.id, scaled);
  }

  private pumpBatchPrecompute(gen: number): void {
    if (gen !== this.preloadGen || !this.editorActive || !this.isBatch() || !this.assets ||
      this.exportModalOpen || !!this.exportAttempt || this.cropOpen || this.framingOpen || this.choosingPhoto) {
      return;
    }
    if (this.busy || this.rendering || this.toneDragging || this.toneRendering || this.borderLoading ||
      !!this.activeHydrationBasePromise || !!this.activeHydrationDerivedPromise) {
      return;
    }

    const readinessById = new Map<string, PhotoCacheReadiness>();
    for (const item of this.batchItems) {
      if (item.id === this.stagePhotoId) {
        readinessById.set(item.id, {
          decoded: true, geometryReady: true, previewReady: true, toneReady: true, framedReady: true
        });
        continue;
      }
      const expected = this.expectedKeysForItem(item);
      const cached = this.photoCache.get(item.id);
      if (cached) {
        if (!cached.compacted && isFinalLayerReady(item, this.snapshotForCachedEntry(cached), expected)) {
          this.updatePrecomputedLookThumb(item, cached, expected);
          this.compactCachedEntry(cached, item);
          this.photoCacheLru.updateBytes(item.id, cached.estimatedBytes);
        }
        const readiness = evaluatePhotoCacheReadiness(item, this.snapshotForCachedEntry(cached), expected);
        const itemBusy = this.decodeInFlight.has(item.id) ||
          this.renderPrecomputeActiveId === item.id ||
          this.postProcessInFlight.has(item.id) ||
          this.diskSpillInFlight.has(item.id);
        if (!readiness.decoded && !itemBusy) {
          // Purge stale RAM cache entries that require re-decode so they never block serial admission.
          this.photoCacheLru.remove(item.id);
          this.photoCache.delete(item.id);
          this.releaseCachedEntry(cached);
        } else {
          readinessById.set(item.id, readiness);
          continue;
        }
      }
      const disk = this.diskPreviewCache.get(item.id);
      if (disk) {
        const diskSnapshot = this.snapshotForDiskEntry(disk);
        if (isFinalLayerReady(item, diskSnapshot, expected)) {
          readinessById.set(item.id, evaluatePhotoCacheReadiness(item, diskSnapshot, expected));
        } else {
          this.removeDiskCacheEntry(item.id);
        }
      }
    }

    // Spill any cold compacted RAM entries to disk before admitting new work so RAM stays bounded.
    if (this.diskSpillInFlight.size > 0 || this.spillColdEntriesToDisk(gen)) {
      return;
    }

    // Strict serial pipeline: never overlap decode, Vulkan film render, postprocess, or disk spill.
    if (this.decodeInFlight.size > 0 || !!this.renderPrecomputeActiveId || this.postProcessInFlight.size > 0) {
      return;
    }

    const inFlightIds = new Set<string>();
    const candidates: PrecomputeCandidate[] = planPrecomputeCandidates(
      this.batchItems,
      this.activeIndex,
      this.browseDirection,
      readinessById,
      inFlightIds,
      this.diskSpillUnavailable ? BATCH_HOT_RAM_CACHE_COUNT : BATCH_PRELOAD_MAX_AHEAD,
      this.currentPrecomputeOrderContext()
    );
    if (candidates.length === 0) {
      if (this.batchGpuPoolDirty) {
        this.batchGpuPoolDirty = false;
        void taskpool.execute(new taskpool.Task(clearNativeResources, false), taskpool.Priority.LOW).catch(() => {});
      }
      return;
    }

    // Stage 3: Finish postprocess on any already-rendered item first so its intermediates can compact & spill.
    for (const candidate of candidates) {
      if (candidate.stage !== 'postprocess') continue;
      if (this.postProcessInFlight.size >= BATCH_PRECOMPUTE_POSTPROCESS_CONCURRENCY) break;
      const item = this.batchItems[candidate.index];
      if (item) {
        void this.precomputePostProcess(item, gen);
        return;
      }
    }

    // Stage 2: Native film/paper render on any already-decoded item before decoding a new photo.
    for (const candidate of candidates) {
      if (candidate.stage !== 'render') continue;
      const item = this.batchItems[candidate.index];
      if (item) {
        void this.startPrecomputeFilmRender(item, gen);
        return;
      }
    }

    // Stage 1: Decode next highest-priority photo strictly one at a time.
    for (const candidate of candidates) {
      if (candidate.stage !== 'decode') continue;
      if (this.decodePhotoActive + this.decodeRawActive >= BATCH_PRECOMPUTE_PHOTO_DECODE_CONCURRENCY) break;
      if (this.countUncompactedPipelineEntries() >= BATCH_PRECOMPUTE_MAX_UNCOMPACTED) break;
      const item = this.batchItems[candidate.index];
      if (!item) continue;
      const knownPhoto = isKnownPhotoFilename(item.name);
      if (!knownPhoto) {
        if (this.decodeRawActive >= BATCH_PRECOMPUTE_RAW_DECODE_CONCURRENCY || this.predecodeOperation !== 0) {
          continue;
        }
      }
      if (!this.canAdmitPrecomputeDecode(item.id, !knownPhoto)) continue;
      void this.startPrecomputeDecode(item, gen, !knownPhoto);
      return;
    }
  }

  private startPrecomputeDecode(item: BatchPhotoState, gen: number, isRawSlot: boolean): Promise<boolean> {
    const existing = this.decodeInFlight.get(item.id);
    if (existing) return existing;
    if (isRawSlot) this.decodeRawActive++;
    else this.decodePhotoActive++;
    const promise = this.decodeIntoCache(item, gen).finally(() => {
      if (isRawSlot) this.decodeRawActive = Math.max(0, this.decodeRawActive - 1);
      else this.decodePhotoActive = Math.max(0, this.decodePhotoActive - 1);
      if (this.decodeInFlight.get(item.id) === promise) {
        this.decodeInFlight.delete(item.id);
      }
      if (gen === this.preloadGen) this.queueBatchPrecomputePump(gen);
    });
    this.decodeInFlight.set(item.id, promise);
    return promise;
  }

  private async decodeIntoCache(item: BatchPhotoState, gen: number): Promise<boolean> {
    const started = Date.now();
    const targetId = item.id;
    const targetUri = item.uri;
    const isHardStale = (): boolean => !this.editorActive || this.exportModalOpen || !!this.exportAttempt ||
      !this.batchItems.some((entry: BatchPhotoState) => entry.id === targetId);
    const isCancelled = (): boolean => isHardStale() ||
      (gen !== this.preloadGen && this.activeItem()?.id !== targetId);
    const existingAtStart = this.photoCache.get(targetId);
    if (isHardStale() || this.stagePhotoId === targetId || (existingAtStart && existingAtStart.input && existingAtStart.original)) {
      return false;
    }

    const knownPhoto = isKnownPhotoFilename(item.name);
    const knownRaw = isKnownRawFilename(item.name);
    const needsFilmRender = hasBatchMaterials(item);
    const skipOriginalForFilmRender = needsFilmRender && this.baseThumbs.has(targetId);
    const needRawDisplay = !(skipOriginalForFilmRender && item.widthPx > 0 && item.linear);
    const cacheDir = (this.getUIContext().getHostContext() as common.UIAbilityContext).cacheDir;
    let file: fs.File | undefined;
    let operation = 0;
    let raw = false;
    try {
      file = fs.openSync(targetUri, fs.OpenMode.READ_ONLY);
      let frame: RawFrame | undefined;
      let directOriginal: image.PixelMap | undefined;
      let frameWidth = 0;
      let frameHeight = 0;
      let frameWarning = '';
      let rotation = 0;
      if (knownPhoto) {
        if (!needsFilmRender) {
          const direct = await this.readPhotoPixelMapOnly(file.fd, () => isCancelled());
          directOriginal = direct.pixelMap;
          frameWidth = direct.width;
          frameHeight = direct.height;
        } else {
          frame = await this.readPhoto(file.fd, true, () => isCancelled());
          frameWidth = frame.width;
          frameHeight = frame.height;
        }
      } else {
        operation = nativeEngine.beginOperation();
        this.decodeOperations.set(targetId, operation);
        try {
          frame = await taskpool.execute(
            new taskpool.Task(decodeRaw, file.fd, cacheDir, operation, needRawDisplay, needsFilmRender), taskpool.Priority.LOW
          ) as RawFrame;
          raw = true;
          frameWidth = frame.width;
          frameHeight = frame.height;
          frameWarning = frame.warning ?? '';
        } catch (err) {
          if (isCancelled()) return false;
          if (knownRaw) return false;
          if (!needsFilmRender) {
            const direct = await this.readPhotoPixelMapOnly(file.fd, () => isCancelled());
            directOriginal = direct.pixelMap;
            frameWidth = direct.width;
            frameHeight = direct.height;
          } else {
            frame = await this.readPhoto(file.fd, true, () => isCancelled());
            frameWidth = frame.width;
            frameHeight = frame.height;
          }
        }
      }
      if (isCancelled() || this.stagePhotoId === targetId) {
        directOriginal?.release();
        return false;
      }
      if (raw && frame) {
        if (frame.displayPixels) {
          rotation = await rawPreviewRotation(file.fd, frame.displayPixels, frameWidth, frameHeight);
        } else if (!needRawDisplay) {
          rotation = item.rawRotation;
        } else {
          return false;
        }
      }
      if (isCancelled() || this.stagePhotoId === targetId) {
        directOriginal?.release();
        return false;
      }
      let original: image.PixelMap | undefined = directOriginal;
      if (!original && !skipOriginalForFilmRender && frame) {
        const buf = frame.displayPixels ?? frame.pixels;
        if (!buf || (raw && !frame.displayPixels)) return false;
        original = orientedPixelMap(buf, frameWidth, frameHeight, rotation);
      }
      const existingNow = this.photoCache.get(targetId);
      if (isHardStale() || this.stagePhotoId === targetId ||
        (existingNow && existingNow.input && (existingNow.original || skipOriginalForFilmRender))) {
        original?.release();
        return false;
      }
      const liveItem = this.batchItems.find((entry: BatchPhotoState) => entry.id === targetId);
      if (!liveItem) {
        original?.release();
        return false;
      }
      liveItem.linear = raw;
      liveItem.widthPx = frameWidth;
      liveItem.heightPx = frameHeight;
      liveItem.rawRotation = rotation;
      liveItem.failedLoad = false;
      liveItem.warning = frameWarning;
      this.applyPendingCropIfNeeded(liveItem, frameWidth, frameHeight, rotation);
      if (!this.baseThumbs.has(targetId) && original) {
        const thumb = this.scaleThumbFromPixelMap(original, 200);
        if (thumb) this.setThumb(this.baseThumbs, targetId, thumb);
      }
      const entry: CachedPhotoEntry = {
        id: targetId,
        uri: targetUri,
        input: frame ? frame.pixels : undefined,
        linear: raw,
        widthPx: frameWidth,
        heightPx: frameHeight,
        rawRotation: rotation,
        warning: liveItem.warning,
        original,
        croppedOriginalKey: '',
        previewKey: '',
        croppedPreviewKey: '',
        tonedFullKey: '',
        croppedTonedKey: '',
        framedKey: '',
        compacted: false,
        estimatedBytes: 0
      };
      this.compactCachedEntry(entry, liveItem);
      entry.estimatedBytes = this.estimateEntryBytes(entry);
      this.stashEntryIntoCache(entry, this.stagePhotoId);
      AppLog.record('precompute decode id=' + targetId + ' raw=' + raw + ' compacted=' + entry.compacted +
        ' bytes=' + entry.estimatedBytes + ' ms=' + (Date.now() - started));
      return true;
    } catch (_) {
      return false;
    } finally {
      try { if (file) fs.closeSync(file); } catch (_) {}
      if (operation) {
        nativeEngine.endOperation(operation);
        if (this.decodeOperations.get(targetId) === operation) {
          this.decodeOperations.delete(targetId);
        }
      }
    }
  }

  private startPrecomputeFilmRender(item: BatchPhotoState, gen: number): Promise<boolean> {
    const targetId = item.id;
    const entry = this.photoCache.get(targetId);
    if (!entry || !hasBatchMaterials(item) || !this.assets) return Promise.resolve(false);
    const wantRenderKey = renderCacheKey(item.film, item.paper, item.values);
    if (!wantRenderKey || (entry.preview && entry.previewKey === wantRenderKey)) {
      return Promise.resolve(true);
    }

    const started = Date.now();
    let inputCopy: ArrayBuffer | undefined;
    if (entry.input) {
      // Transfer ownership directly to taskpool instead of cloning a duplicate 23 MB RAW float32 buffer.
      inputCopy = entry.input;
      entry.input = undefined;
      entry.estimatedBytes = this.estimateEntryBytes(entry);
      this.photoCacheLru.updateBytes(targetId, entry.estimatedBytes);
    } else if (!entry.linear && entry.rawRotation === 0 && entry.original && !entry.originalFromDisk) {
      try {
        inputCopy = this.extractRgbaBuffer(entry.original);
      } catch (_) {
        inputCopy = undefined;
      }
    }
    if (!inputCopy) return Promise.resolve(false);
    const width = entry.widthPx;
    const height = entry.heightPx;
    const linear = entry.linear;
    const rotation = entry.rawRotation;
    const params = this.paramsFor(item.film, item.paper, linear, item.values);
    const operation = nativeEngine.beginOperation();
    const dirSnapshot = this.browseDirection;

    this.renderPrecomputeActiveId = targetId;
    this.renderPrecomputeTargetKey = wantRenderKey;
    this.renderPrecomputeOperation = operation;
    this.batchGpuPoolDirty = true;

    const promise = (async (): Promise<boolean> => {
      try {
        const noTone: number[] = [];
        const task = new taskpool.Task(
          renderPixels,
          this.assets,
          inputCopy,
          width,
          height,
          params,
          linear,
          rotation,
          fullPhoto(),
          operation,
          true,
          noTone,
          true
        );
        task.setTransferList([inputCopy]);
        const rendered = await taskpool.execute(task, taskpool.Priority.LOW) as image.PixelMap;
        const liveEntry = this.photoCache.get(targetId);
        const liveItem = this.batchItems.find((e: BatchPhotoState) => e.id === targetId);
        const currentRenderKey = liveItem && hasBatchMaterials(liveItem)
          ? renderCacheKey(liveItem.film, liveItem.paper, liveItem.values)
          : '';
        if (!this.editorActive || this.exportModalOpen || !!this.exportAttempt ||
          !liveEntry || !liveItem || this.stagePhotoId === targetId || currentRenderKey !== wantRenderKey) {
          rendered.release();
          if (liveEntry && !liveEntry.compacted && !liveEntry.input && !liveEntry.preview) {
            this.photoCacheLru.remove(targetId);
            this.photoCache.delete(targetId);
            this.releaseOrDeferCachedEntry(targetId, liveEntry);
          }
          return false;
        }
        liveEntry.preview?.release();
        liveEntry.croppedPreview?.release();
        liveEntry.croppedPreview = undefined;
        liveEntry.croppedPreviewKey = '';
        liveEntry.preview = rendered;
        liveEntry.previewKey = wantRenderKey;
        if (liveEntry.tonedFull && !liveEntry.tonedFullKey.startsWith(wantRenderKey + '|')) {
          liveEntry.tonedFull.release();
          liveEntry.tonedFull = undefined;
          liveEntry.tonedFullKey = '';
          liveEntry.croppedToned?.release();
          liveEntry.croppedToned = undefined;
          liveEntry.croppedTonedKey = '';
        }
        if (liveEntry.framed && !liveEntry.framedKey.startsWith(wantRenderKey + '|')) {
          liveEntry.framed.release();
          liveEntry.framed = undefined;
          liveEntry.framedKey = '';
        }
        liveEntry.compacted = false;
        const expected = this.expectedKeysForItem(liveItem);
        if (isFinalLayerReady(liveItem, this.snapshotForCachedEntry(liveEntry), expected)) {
          this.updatePrecomputedLookThumb(liveItem, liveEntry, expected);
          this.compactCachedEntry(liveEntry, liveItem);
        } else {
          liveEntry.estimatedBytes = this.estimateEntryBytes(liveEntry);
        }
        this.photoCacheLru.updateBytes(targetId, liveEntry.estimatedBytes);
        if (liveEntry.compacted) {
          this.spillColdEntriesToDisk(gen);
        }
        this.evictPhotoCacheIfNeeded(targetId);
        AppLog.record('precompute render id=' + targetId + ' dir=' + dirSnapshot + ' compacted=' + liveEntry.compacted +
          ' cacheMB=' + (this.photoCacheLru.totalBytes() / (1024 * 1024)).toFixed(1) + ' ms=' + (Date.now() - started));
        return true;
      } catch (_) {
        const orphaned = this.photoCache.get(targetId);
        if (orphaned && !orphaned.compacted && !orphaned.input && !orphaned.preview) {
          this.photoCacheLru.remove(targetId);
          this.photoCache.delete(targetId);
          this.releaseOrDeferCachedEntry(targetId, orphaned);
        }
        return false;
      } finally {
        nativeEngine.endOperation(operation);
        if (this.renderPrecomputeOperation === operation) this.renderPrecomputeOperation = 0;
        if (this.renderPrecomputeActiveId === targetId) {
          this.renderPrecomputeActiveId = '';
          this.renderPrecomputeTargetKey = '';
          this.renderPrecomputePromise = undefined;
        }
        if (gen === this.preloadGen) this.queueBatchPrecomputePump(gen);
      }
    })();

    this.renderPrecomputePromise = promise;
    return promise;
  }

  private async precomputePostProcess(item: BatchPhotoState, gen: number): Promise<void> {
    const targetId = item.id;
    if (this.postProcessInFlight.has(targetId)) return;
    this.postProcessInFlight.add(targetId);
    const started = Date.now();
    try {
      let entry = this.photoCache.get(targetId);
      let liveItem = this.batchItems.find((e: BatchPhotoState) => e.id === targetId);
      if (gen !== this.preloadGen || !this.editorActive || !entry || !liveItem || this.stagePhotoId === targetId) {
        return;
      }
      this.applyPendingCropIfNeeded(liveItem, entry.widthPx, entry.heightPx, entry.rawRotation);
      let expected = this.expectedKeysForItem(liveItem);
      const toneAlreadyReady = expected.tonedFullKey.length > 0 &&
        !!entry.tonedFull && entry.tonedFullKey === expected.tonedFullKey;
      if (expected.renderKey && !toneAlreadyReady && (!entry.preview || entry.previewKey !== expected.renderKey)) {
        return;
      }

      // Async tone pass on taskpool (uses detached ArrayBuffer copy, zero PixelMap race).
      if (expected.tonedFullKey && (!entry.tonedFull || entry.tonedFullKey !== expected.tonedFullKey)) {
        const toneSource = expected.renderKey ? entry.preview : (entry.originalFromDisk ? undefined : entry.original);
        if (!toneSource) return;
        const sentTone = liveItem.tone.slice();
        const sentToneFullKey = expected.tonedFullKey;
        const nextToned = await this.renderToneOnPixelMap(toneSource, sentTone, taskpool.Priority.LOW);
        entry = this.photoCache.get(targetId);
        liveItem = this.batchItems.find((e: BatchPhotoState) => e.id === targetId);
        if (gen !== this.preloadGen || !this.editorActive || !entry || !liveItem || this.stagePhotoId === targetId) {
          nextToned.release();
          return;
        }
        expected = this.expectedKeysForItem(liveItem);
        if (expected.tonedFullKey !== sentToneFullKey) {
          nextToned.release();
          return;
        }
        entry.tonedFull?.release();
        entry.croppedToned?.release();
        entry.croppedToned = undefined;
        entry.croppedTonedKey = '';
        entry.tonedFull = nextToned;
        entry.tonedFullKey = sentToneFullKey;
      }

      // Async border overlay load if needed.
      const border = this.borders.find((b: FrameBorder) => b.id === liveItem!.borderId) ?? NO_FRAME;
      let overlay: image.PixelMap | undefined = border.width > 0 ? this.borderOverlayCache.get(border.id) : undefined;
      if (expected.framedKey && border.width > 0 && !overlay) {
        overlay = await this.getOrLoadBorderOverlay(border);
        entry = this.photoCache.get(targetId);
        liveItem = this.batchItems.find((e: BatchPhotoState) => e.id === targetId);
        if (gen !== this.preloadGen || !this.editorActive || !entry || !liveItem || this.stagePhotoId === targetId) {
          return;
        }
        expected = this.expectedKeysForItem(liveItem);
        const postOverlayToneReady = expected.tonedFullKey.length > 0 &&
          !!entry.tonedFull && entry.tonedFullKey === expected.tonedFullKey;
        if (expected.renderKey && !postOverlayToneReady && (!entry.preview || entry.previewKey !== expected.renderKey)) return;
        if (expected.tonedFullKey && (!entry.tonedFull || entry.tonedFullKey !== expected.tonedFullKey)) return;
      }

      // Guard against foreground busy before lightweight Canvas crop/border composition.
      if (gen !== this.preloadGen || this.busy || this.rendering || this.toneDragging ||
        this.exportModalOpen || !!this.exportAttempt) {
        return;
      }

      const geomKey = expected.geometryKey;
      if (geomKey === 'full') {
        entry.croppedOriginal?.release();
        entry.croppedOriginal = undefined;
        entry.croppedOriginalKey = '';
        entry.croppedPreview?.release();
        entry.croppedPreview = undefined;
        entry.croppedPreviewKey = '';
        entry.croppedToned?.release();
        entry.croppedToned = undefined;
        entry.croppedTonedKey = '';
      } else {
        if (!expected.renderKey && !expected.tonedFullKey && entry.original && !entry.originalFromDisk &&
          (!entry.croppedOriginal || entry.croppedOriginalKey !== geomKey)) {
          entry.croppedOriginal?.release();
          entry.croppedOriginal = editedPhoto(entry.original, liveItem.geometry);
          entry.croppedOriginalKey = entry.croppedOriginal ? geomKey : '';
        }
        if (expected.renderKey && !expected.tonedFullKey && entry.preview &&
          (!entry.croppedPreview || entry.croppedPreviewKey !== (expected.renderKey + '|' + geomKey))) {
          entry.croppedPreview?.release();
          entry.croppedPreview = editedPhoto(entry.preview, liveItem.geometry);
          entry.croppedPreviewKey = entry.croppedPreview ? (expected.renderKey + '|' + geomKey) : '';
        }
        if (expected.tonedFullKey && entry.tonedFull &&
          (!entry.croppedToned || entry.croppedTonedKey !== (expected.tonedFullKey + '|' + geomKey))) {
          entry.croppedToned?.release();
          entry.croppedToned = editedPhoto(entry.tonedFull, liveItem.geometry);
          entry.croppedTonedKey = entry.croppedToned ? (expected.tonedFullKey + '|' + geomKey) : '';
        }
      }

      if (!expected.framedKey) {
        entry.framed?.release();
        entry.framed = undefined;
        entry.framedKey = '';
      } else if (!entry.framed || entry.framedKey !== expected.framedKey) {
        const liveBorder = this.borders.find((b: FrameBorder) => b.id === liveItem!.borderId) ?? NO_FRAME;
        const liveOverlay = liveBorder.width > 0 ? (this.borderOverlayCache.get(liveBorder.id) ?? overlay) : undefined;
        if (liveBorder.id && (liveBorder.width === 0 || liveOverlay)) {
          const framing = liveItem.borderFramings.get(this.framingKey(liveBorder, liveItem.geometry.angle));
          const usableOriginal = entry.originalFromDisk ? undefined : entry.original;
          const usableCroppedOriginal = entry.originalFromDisk ? undefined : entry.croppedOriginal;
          const fullMap = entry.tonedFull ?? entry.preview ?? usableOriginal;
          const baseMap = entry.croppedToned ?? entry.tonedFull ?? entry.croppedPreview ?? entry.preview ??
            usableCroppedOriginal ?? usableOriginal;
          const borderSrc = framing ? fullMap : baseMap;
          if (borderSrc) {
            const borderFilmName = this.borderFilm(expected.renderKey ? liveItem.film : '');
            const nextFramed = composeBorder(borderSrc, liveBorder, liveOverlay,
              borderFilmName, 0, framing);
            entry.framed?.release();
            entry.framed = nextFramed;
            entry.framedKey = expected.framedKey;
          }
        }
      }

      this.updatePrecomputedLookThumb(liveItem, entry, expected);
      this.compactCachedEntry(entry, liveItem);
      entry.estimatedBytes = this.estimateEntryBytes(entry);
      this.photoCacheLru.updateBytes(targetId, entry.estimatedBytes);
      if (entry.compacted) {
        this.spillColdEntriesToDisk(gen);
      }
      this.evictPhotoCacheIfNeeded(targetId);
      AppLog.record('precompute ready id=' + targetId + ' render=' + (expected.renderKey.length > 0) +
        ' tone=' + (expected.tonedFullKey.length > 0) + ' framed=' + (expected.framedKey.length > 0) +
        ' compacted=' + entry.compacted + ' cacheMB=' + (this.photoCacheLru.totalBytes() / (1024 * 1024)).toFixed(1) +
        ' ms=' + (Date.now() - started));
    } catch (_) {
      // Best-effort background precomputation; foreground switch will compute if missed.
    } finally {
      this.postProcessInFlight.delete(targetId);
      if (gen === this.preloadGen) this.queueBatchPrecomputePump(gen);
    }
  }

  private getItemThumb(id: string): image.PixelMap | undefined {
    return this.lookThumbs.get(id) ?? this.baseThumbs.get(id);
  }

  private setThumb(map: Map<string, image.PixelMap>, id: string, next: image.PixelMap | undefined): void {
    const prev = map.get(id);
    if (prev && prev !== next) prev.release();
    if (next) map.set(id, next);
    else map.delete(id);
    this.thumbRevision++;
  }

  private invalidateLookThumb(id: string): void {
    const prev = this.lookThumbs.get(id);
    if (!prev) return;
    this.lookThumbs.delete(id);
    prev.release();
    this.thumbRevision++;
  }

  private clearItemThumbs(id: string): void {
    const base = this.baseThumbs.get(id);
    if (base) {
      this.baseThumbs.delete(id);
      base.release();
    }
    const look = this.lookThumbs.get(id);
    if (look) {
      this.lookThumbs.delete(id);
      look.release();
    }
    this.thumbRevision++;
  }

  private clearAllThumbs(): void {
    this.thumbQueueGen++;
    this.baseThumbs.forEach((map: image.PixelMap) => map.release());
    this.lookThumbs.forEach((map: image.PixelMap) => map.release());
    this.baseThumbs.clear();
    this.lookThumbs.clear();
    this.thumbRevision++;
  }

  private scaleThumbFromPixelMap(source: image.PixelMap, maxEdge: number = 200): image.PixelMap | undefined {
    try {
      const size = source.getImageInfoSync().size;
      if (!size.width || !size.height) return undefined;
      const scale = Math.min(1, maxEdge / Math.max(size.width, size.height));
      const width = Math.max(1, Math.round(size.width * scale));
      const height = Math.max(1, Math.round(size.height * scale));
      const thumb = image.createPixelMapSync({
        size: { width, height }, editable: true, pixelFormat: image.PixelMapFormat.RGBA_8888
      });
      try {
        const sampling = new drawing.SamplingOptions(drawing.FilterMode.FILTER_MODE_LINEAR);
        new drawing.Canvas(thumb).drawImageRect(source, { left: 0, top: 0, right: width, bottom: height }, sampling);
        return thumb;
      } catch (_) {
        thumb.release();
        return undefined;
      }
    } catch (_) {
      return undefined;
    }
  }

  private updateActiveLookThumb(): void {
    const active = this.activeItem();
    if (!active) return;
    if (!hasBatchMaterials(active) && !this.hasGeometry() && !this.borderId && !hasToneAdjustments(this.tone)) {
      this.invalidateLookThumb(active.id);
      return;
    }
    const source = this.printMap();
    if (!source) return;
    const scaled = this.scaleThumbFromPixelMap(source, 200);
    if (scaled) this.setThumb(this.lookThumbs, active.id, scaled);
  }

  private async enqueueThumbs(items: BatchPhotoState[], resetQueue: boolean = false): Promise<void> {
    if (resetQueue) this.thumbQueueGen++;
    const gen = this.thumbQueueGen;
    for (const item of items) {
      if (gen !== this.thumbQueueGen || !this.editorActive) return;
      if (this.baseThumbs.has(item.id) || item.failedLoad) continue;
      if (this.exportModalOpen) {
        await new Promise<void>((resolve) => setTimeout(resolve, 150));
        if (gen !== this.thumbQueueGen || !this.editorActive) return;
      }
      const thumb = await this.readThumbFromUri(item.uri);
      if (gen !== this.thumbQueueGen || !this.editorActive) {
        thumb?.release();
        return;
      }
      if (thumb) {
        if (this.batchItems.some((entry: BatchPhotoState) => entry.id === item.id)) {
          this.setThumb(this.baseThumbs, item.id, thumb);
        } else {
          thumb.release();
        }
      }
    }
  }

  @State private borderId: string = '';
  @State private borderLoading: boolean = false;
  @State private borderListWidth: number = 336;
  private readonly borderStripScroller: Scroller = new Scroller();
  private readonly materialStripScroller: Scroller = new Scroller();
  @State private fanVisible: boolean = false;
  @State private fanPosition: number = 0;
  @State private fanPages: MaterialPage[] = [];
  @State private fanHeight: number = 170;
  private borderRequest: number = 0;
  private borderOverlay?: image.PixelMap;
  @State private borderSourceRevision: number = 0;
  private borders: FrameBorder[] = BUILT_IN_FRAME_BORDERS;
  @State private borderOrder: string[] = [];
  @State private showBorderOrderHint: boolean = false;
  private borderOrderHintSeen: boolean = false;
  @State private framed: image.PixelMap | undefined = undefined;

  @State private cropOpen: boolean = false;
  @State private framingOpen: boolean = false;
  private readonly borderFramings: Map<string, BorderFraming> = new Map<string, BorderFraming>();
  @State private croppedOriginal?: image.PixelMap = undefined;
  @State private croppedPreview?: image.PixelMap = undefined;
  private geometry: PhotoGeometry = fullPhoto();

  private hasGeometry(): boolean { return this.geometry.angle !== 0 || hasCrop(this.geometry); }

  private untonedFull(): image.PixelMap | undefined {
    return this.hasMaterials() ? this.preview : (this.stageOriginalFromDisk ? undefined : this.original);
  }

  private untonedDisplayBase(): image.PixelMap | undefined {
    return this.hasMaterials()
      ? (this.croppedPreview ?? this.preview)
      : (this.croppedOriginal ?? this.original);
  }

  private effectiveFull(): image.PixelMap | undefined {
    return this.tonedFull ?? this.preview ?? this.original;
  }

  private printMap(): image.PixelMap | undefined {
    return this.framed ?? this.borderBase();
  }

  private displayedPhoto(): image.PixelMap | undefined {
    if (this.compare) return this.croppedOriginal ?? this.original ?? this.printMap();
    if (this.toneDragging && !this.framed) return this.untonedDisplayBase() ?? this.printMap();
    return this.printMap();
  }

  private activeColorFilter(): ColorFilter {
    if (!this.compare && this.toneDragging && !this.framed && this.untonedDisplayBase() &&
      hasToneAdjustments(this.tone)) {
      return new ColorFilter(buildToneColorMatrix(this.tone[0], this.tone[1], this.tone[2], 1));
    }
    return IDENTITY_COLOR_FILTER;
  }

  private applyGeometry(next: PhotoGeometry): void {
    if (!this.original) return;
    const current = this.geometry;
    if (current.angle === next.angle && current.left === next.left && current.top === next.top &&
      current.right === next.right && current.bottom === next.bottom &&
      (current.ratio === next.ratio || !hasCrop(next))) {
      this.geometry = next;
      this.cropOpen = false;
      return;
    }
    let original: image.PixelMap | undefined;
    let preview: image.PixelMap | undefined;
    let tonedCropped: image.PixelMap | undefined;
    try {
      original = editedPhoto(this.original, next);
      if (this.preview) preview = editedPhoto(this.preview, next);
      if (this.tonedFull) tonedCropped = editedPhoto(this.tonedFull, next);
      const nextFull = this.tonedFull ?? this.preview ?? this.original;
      const nextBase = tonedCropped ?? this.tonedFull ?? preview ?? this.preview ?? original ?? this.original;
      this.replaceFrame(nextBase, nextFull, this.goodFilm, false);
      this.borderFramings.clear();
      const oldOriginal = this.croppedOriginal;
      const oldPreview = this.croppedPreview;
      const oldCroppedToned = this.croppedToned;
      this.croppedOriginal = original;
      this.croppedPreview = preview;
      this.croppedToned = tonedCropped;
      this.borderSourceRevision++;
      this.geometry = next;
      this.stageGeometryKey = geometryCacheKey(next);
      this.stageFramedKey = this.currentStageFramedKey();
      this.compare = false;
      this.resetZoom();
      this.dirty = true;
      this.cropOpen = false;
      this.message = '';
      oldOriginal?.release();
      oldPreview?.release();
      oldCroppedToned?.release();
      const active = this.activeItem();
      if (active && active.uri === this.sourceUri) {
        active.geometry = clonePhotoGeometry(next);
        active.pendingCropRatio = '';
        active.borderFramings.clear();
        active.dirty = true;
        active.exported = false;
        this.bumpBatch();
        this.updateActiveLookThumb();
      }
      AppLog.record('composition applied ' + this.displayedWidth() + 'x' + this.displayedHeight());
      if (this.isBatch()) this.scheduleBatchPreload(260);
    } catch (err) {
      original?.release();
      preview?.release();
      tonedCropped?.release();
      AppLog.failure('composition', err as BusinessError);
      this.cropOpen = false;
      this.message = '裁切或旋转失败，请重试';
    }
  }

  private resetGeometry(): void {
    this.cropOpen = false;
    this.framingOpen = false;
    this.geometry = fullPhoto();
    this.stageGeometryKey = 'full';
    const croppedOriginal = this.croppedOriginal;
    const croppedPreview = this.croppedPreview;
    const croppedToned = this.croppedToned;
    this.croppedOriginal = undefined;
    this.croppedPreview = undefined;
    this.croppedToned = undefined;
    croppedOriginal?.release();
    croppedPreview?.release();
    croppedToned?.release();
  }

  private borderBase(): image.PixelMap | undefined {
    return this.croppedToned ?? this.tonedFull ?? this.croppedPreview ?? this.preview ?? this.croppedOriginal ?? this.original;
  }

  private currentBorder(): FrameBorder {
    return this.borders.find((border: FrameBorder) => border.id === this.borderId) ?? NO_FRAME;
  }

  private borderFilm(film: string): string {
    return this.filmProfile(film || DEFAULT_FILM).name;
  }

  private framingKey(border: FrameBorder, angle: number): string {
    return border.id + ':' + angle;
  }

  private framingFor(border: FrameBorder, angle: number = this.geometry.angle): BorderFraming | undefined {
    return this.borderFramings.get(this.framingKey(border, angle));
  }

  private borderBaseSize(): image.Size | undefined {
    const map = this.borderBase();
    if (map) {
      try { return map.getImageInfoSync().size; } catch (_) {}
    }
    if (this.widthPx <= 0 || this.heightPx <= 0) return undefined;
    const totalRot = (this.rawRotation + this.geometry.angle) % 360;
    const sideways = totalRot % 180 !== 0;
    const rotW = sideways ? this.heightPx : this.widthPx;
    const rotH = sideways ? this.widthPx : this.heightPx;
    return {
      width: Math.max(1, Math.round(rotW * (this.geometry.right - this.geometry.left))),
      height: Math.max(1, Math.round(rotH * (this.geometry.bottom - this.geometry.top)))
    };
  }

  private canAdjustFraming(): boolean {
    const border = this.currentBorder();
    const size = this.borderBaseSize();
    if (!size || !border.windows.length) return false;
    return !!this.framingFor(border) || border.windows.some((_window: number[], index: number) => {
      const aperture = borderAperture(border, index);
      return Math.min(Math.abs(size.width - size.height * aperture),
        Math.abs(size.height - size.width / aperture)) > 1;
    });
  }

  private async openGeometryEditor(wantFraming: boolean): Promise<void> {
    if (this.busy || !this.hasStagePhoto()) return;
    this.cancelBatchPreload();
    this.stopPreview(true);
    this.borderRequest++;
    this.borderLoading = false;
    this.compare = false;
    const targetId = this.stagePhotoId;
    const needPreview = this.hasMaterials() && !this.preview;
    const needTone = hasToneAdjustments(this.tone) && !this.tonedFull;
    if (!this.original || this.stageOriginalFromDisk || needPreview || needTone) {
      const ok = await this.ensureActiveStageHydrated({
        needInput: needPreview,
        needOriginal: true,
        needPreview: needPreview,
        needTone: needTone
      });
      if (!ok || !this.editorActive || this.stagePhotoId !== targetId) return;
    }
    if (wantFraming && this.canAdjustFraming()) this.framingOpen = true;
    else this.cropOpen = true;
  }

  private defaultFraming(): PhotoGeometry {
    const source = this.effectiveFull();
    const size = source!.getImageInfoSync().size;
    const aspect = this.geometry.angle % 180 === 0 ? size.width / size.height : size.height / size.width;
    return centeredBorderFraming(this.geometry, borderAperture(this.currentBorder()), aspect);
  }

  private setFramed(next: image.PixelMap | undefined): void {
    const old = this.framed;
    this.framed = next;
    old?.release();
  }

  private currentStageFramedKey(): string {
    if (!this.borderId) return '';
    const baseKey = (this.tonedFull && this.stageToneKey)
      ? this.stageToneKey
      : (this.preview && this.stagePreviewKey ? this.stagePreviewKey : 'orig');
    const borderFilmName = this.borderFilm(this.preview ? this.goodFilm : '');
    const fKey = framingCacheKey(this.borderId, this.geometry.angle, this.borderFramings);
    return framedCacheKey(baseKey, geometryCacheKey(this.geometry), this.borderId, borderFilmName, fKey);
  }

  private replaceFrame(photo: image.PixelMap, full: image.PixelMap, film: string,
    useSavedFraming: boolean = true): void {
    const border = this.currentBorder();
    const framing = useSavedFraming ? this.framingFor(border) : undefined;
    this.setFramed(border.id ? composeBorder(framing ? full : photo, border, this.borderOverlay,
      this.borderFilm(film), 0, framing) : undefined);
    this.stageFramedKey = this.framed ? this.currentStageFramedKey() : '';
  }

  private applyBorderFraming(next: PhotoGeometry): void {
    const border = this.currentBorder();
    const photo = this.borderBase();
    const full = this.effectiveFull();
    if (!photo || !full || !borderAperture(border)) return;
    const initial = this.defaultFraming();
    const isDefault = Math.abs(next.left - initial.left) < 1e-6 && Math.abs(next.right - initial.right) < 1e-6 &&
      Math.abs(next.top - initial.top) < 1e-6 && Math.abs(next.bottom - initial.bottom) < 1e-6;
    const key = this.framingKey(border, this.geometry.angle);
    const size = photo.getImageInfoSync().size;
    const framing: BorderFraming = {angle: next.angle, ratio: next.ratio, left: next.left,
      top: next.top, right: next.right, bottom: next.bottom, baseAspect: size.width / size.height};
    try {
      this.setFramed(composeBorder(isDefault ? photo : full, border, this.borderOverlay,
        this.borderFilm(this.goodFilm), 0, isDefault ? undefined : framing));
      if (isDefault) this.borderFramings.delete(key);
      else this.borderFramings.set(key, framing);
      this.stageFramedKey = this.framed ? this.currentStageFramedKey() : '';
      this.borderSourceRevision++;
      this.dirty = true;
      this.resetZoom();
      this.message = '';
      this.framingOpen = false;
      const active = this.activeItem();
      if (active && active.uri === this.sourceUri) {
        active.borderFramings.clear();
        this.borderFramings.forEach((value: BorderFraming, mapKey: string) => {
          active.borderFramings.set(mapKey, value);
        });
        active.dirty = true;
        active.exported = false;
        this.bumpBatch();
        this.updateActiveLookThumb();
      }
      AppLog.record('border framing applied ' + border.id);
      if (this.isBatch()) this.scheduleBatchPreload(260);
    } catch (err) {
      AppLog.failure('border framing', err as BusinessError);
      this.framingOpen = false;
      this.message = '边框取景应用失败，请重试';
    }
  }

  private resetBorder(): void {
    this.borderRequest++;
    this.borderLoading = false;
    this.borderId = '';
    this.stageFramedKey = '';
    this.borderFramings.clear();
    const framed = this.framed;
    this.framed = undefined;
    framed?.release();
    this.borderOverlay = undefined;
  }

  private async chooseBorder(border: FrameBorder): Promise<void> {
    if (this.busy || !this.hasStagePhoto()) return;
    if (!this.borderLoading && border.id === this.borderId) return;
    this.cancelBatchPreload();
    const request = ++this.borderRequest;
    const targetId = this.stagePhotoId;
    this.borderLoading = true;
    try {
      const overlay = await this.getOrLoadBorderOverlay(border);
      if (request !== this.borderRequest || !this.editorActive || this.stagePhotoId !== targetId) return;
      const framing = this.framingFor(border);
      const needPreview = this.hasMaterials() && !this.preview;
      const needTone = hasToneAdjustments(this.tone) && !this.tonedFull;
      let photo = framing ? this.effectiveFull() : this.borderBase();
      if (!photo || this.stageOriginalFromDisk || needPreview || needTone) {
        const ok = await this.ensureActiveStageHydrated({
          needInput: needPreview,
          needOriginal: true,
          needPreview: needPreview,
          needTone: needTone
        });
        if (!ok || request !== this.borderRequest || !this.editorActive || this.stagePhotoId !== targetId) return;
        photo = framing ? this.effectiveFull() : this.borderBase();
      }
      if (!photo || request !== this.borderRequest || !this.editorActive) return;
      const next = border.id ? composeBorder(photo, border, overlay, this.borderFilm(this.goodFilm), 0, framing) :
        undefined;
      const old = this.framed;
      this.framed = next;
      this.borderOverlay = overlay;
      this.borderId = border.id;
      this.stageFramedKey = this.framed ? this.currentStageFramedKey() : '';
      this.compare = false;
      this.resetZoom();
      this.dirty = true;
      if (!this.rendering) this.message = '';
      old?.release();
      const active = this.activeItem();
      if (active && active.uri === this.sourceUri) {
        active.borderId = border.id;
        active.dirty = this.dirty;
        active.exported = false;
        if (this.isBatch() && this.syncAll) {
          for (let i = 0; i < this.batchItems.length; i++) {
            if (i !== this.activeIndex && applyBorderToItem(this.batchItems[i], border.id)) {
              this.invalidateLookThumb(this.batchItems[i].id);
              this.invalidateCachedDerived(this.batchItems[i].id, false, true);
            }
          }
        }
        this.bumpBatch();
        this.updateActiveLookThumb();
      }
      AppLog.record('border selected ' + (border.id || 'none') + ' ' + this.displayedWidth() + 'x' + this.displayedHeight());
      if (this.isBatch()) this.scheduleBatchPreload(260);
    } catch (err) {
      if (request === this.borderRequest) {
        AppLog.failure('border', err as BusinessError);
        this.message = '边框生成失败，请重试';
      }
    } finally {
      if (request === this.borderRequest) this.borderLoading = false;
    }
  }

  @State private choosingPhoto: boolean = false;

  private pickerRecipeLabel(): string {
    if (!this.pendingRecipe) return '';
    return this.pendingRecipe.filmName + ' × ' + this.pendingRecipe.paperName;
  }

  private choosePhoto(recipe?: HomeRecipe, append: boolean = false): void {
    if ((this.busy && !this.importing) || this.exportModalOpen || !this.assets) return;
    if (append && this.batchItems.length >= BATCH_MAX_PHOTOS) {
      this.message = '单组最多 ' + BATCH_MAX_PHOTOS + ' 张照片';
      return;
    }
    this.stopImport();
    this.cancelBatchPreload();
    this.pickerAppendMode = append;
    this.pickerMaxCount = append ? Math.max(1, BATCH_MAX_PHOTOS - this.batchItems.length) : BATCH_MAX_PHOTOS;
    this.pendingRecipe = recipe;
    this.choosingPhoto = true;
  }

  private cancelPhoto(): void {
    this.pendingRecipe = undefined;
    this.pickerAppendMode = false;
    this.choosingPhoto = false;
  }

  private async confirmPhotos(uris: string[]): Promise<void> {
    const recipe = this.pendingRecipe;
    const append = this.pickerAppendMode;
    this.cancelPhoto();
    if (uris.length === 0) return;
    if (append && this.batchItems.length > 0) {
      this.appendUrisToBatch(uris);
    } else {
      this.requestPhotos(uris, recipe);
    }
  }

  private async chooseFile(append: boolean = false): Promise<void> {
    if ((this.busy && !this.importing) || this.exportModalOpen || !this.assets) return;
    if (append && this.batchItems.length >= BATCH_MAX_PHOTOS) {
      this.message = '单组最多 ' + BATCH_MAX_PHOTOS + ' 张照片';
      return;
    }
    this.stopImport();
    this.cancelBatchPreload();
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = append ? Math.max(1, BATCH_MAX_PHOTOS - this.batchItems.length) : BATCH_MAX_PHOTOS;
      const uris = await new picker.DocumentViewPicker(context).select(options);
      if (this.editorActive && uris.length > 0) {
        if (append && this.batchItems.length > 0) this.appendUrisToBatch(uris);
        else this.requestPhotos(uris);
      }
    } catch (err) {
      AppLog.failure('file picker', err as BusinessError);
      this.message = '无法打开文件选择器，请重试';
    }
  }

  private requestPhotos(uris: string[], recipe?: HomeRecipe): void {
    const hasUnsaved = countUnsavedPhotos(this.batchItems) > 0 || this.dirty || this.rendering ||
      (this.hasStagePhoto() && !this.matched) || this.borderLoading;
    if ((this.hasStagePhoto() || this.batchItems.length > 0) && hasUnsaved) {
      this.replacementUris = uris.slice();
      this.replacementRecipe = recipe;
      this.replaceDialog.open();
    } else {
      void this.openBatch(uris, recipe);
    }
  }

  private finishReplacement(replace: boolean): void {
    const uris = this.replacementUris.slice();
    const recipe = this.replacementRecipe;
    this.replacementUris = [];
    this.replacementRecipe = undefined;
    if (replace && uris.length > 0) void this.openBatch(uris, recipe);
  }

  private currentImport(revision: number): boolean {
    return this.editorActive && revision === this.importRevision;
  }

  private stopImport(): void {
    if (!this.importing) return;
    nativeEngine.cancelOperation(this.importOperation);
    this.importRevision++;
    this.importing = false;
    this.busy = false;
    this.message = '';
    AppLog.record('import cancelled');
  }

  private releaseStageMaps(): void {
    this.cancelActiveHydration();
    const prevOriginal = this.original;
    const prevPreview = this.preview;
    const prevCropOriginal = this.croppedOriginal;
    const prevCropPreview = this.croppedPreview;
    const prevTonedFull = this.tonedFull;
    const prevCroppedToned = this.croppedToned;
    const prevFramed = this.framed;
    this.stagePhotoId = '';
    this.stageOriginalFromDisk = false;
    this.stageGeometryKey = 'full';
    this.stagePreviewKey = '';
    this.stageToneKey = '';
    this.stageFramedKey = '';
    this.toneVersion++;
    this.toneDragging = false;
    this.toneRendering = false;
    this.original = undefined;
    this.preview = undefined;
    this.croppedOriginal = undefined;
    this.croppedPreview = undefined;
    this.tonedFull = undefined;
    this.croppedToned = undefined;
    this.framed = undefined;
    this.borderOverlay = undefined;
    this.input = undefined;
    prevFramed?.release();
    prevCroppedToned?.release();
    prevTonedFull?.release();
    prevCropPreview?.release();
    prevCropOriginal?.release();
    prevPreview?.release();
    prevOriginal?.release();
  }

  private async openBatch(uris: string[], recipe?: HomeRecipe): Promise<void> {
    if (!this.assets || uris.length === 0) return;
    if (recipe && (!this.films.some((stock: Stock) => stock.id === recipe.film) ||
      !this.papers.some((stock: Stock) => stock.id === recipe.paper))) {
      this.message = '卡片材料不存在';
      return;
    }
    const merged = mergeBatchUris([], uris, BATCH_MAX_PHOTOS);
    if (merged.added.length === 0) return;

    this.clearTransientMessageTimer();
    this.stopImport();
    this.cancelRawPredecode();
    this.stopPreview(false);
    this.borderRequest++;
    this.borderLoading = false;
    this.hideFan();
    this.overviewOpen = false;
    this.syncSheetOpen = false;
    this.exportModalOpen = false;
    this.cropOpen = false;
    this.framingOpen = false;
    this.clearAllPhotoCache();
    this.releaseStageMaps();
    this.clearAllThumbs();

    const recipeMonochrome = recipe ? this.filmProfile(recipe.film).monochrome : false;
    const items: BatchPhotoState[] = [];
    for (const uri of merged.added) {
      let name = 'photo';
      try { name = new fileUri.FileUri(uri).name; } catch (_) {}
      items.push(createBatchPhoto(
        'p-' + (++this.batchSequence),
        uri,
        name,
        DEFAULT_PAPER,
        recipe?.film,
        recipe?.paper,
        recipeMonochrome
      ));
    }

    this.batchItems = items;
    this.activeIndex = 0;
    this.previousActiveIndex = -1;
    this.browseDirection = 0;
    this.recentPhotoId = '';
    this.filmstripVisibleRange = undefined;
    this.overviewVisibleRange = undefined;
    this.syncAll = true;
    this.bumpBatch();
    if (recipe) AppLog.record('home recipe batch ' + recipe.id + ' count=' + items.length);
    if (items.length > 1) void this.enqueueThumbs(items.slice(1), true);
    await this.loadActiveBatchItem(
      0,
      merged.truncatedCount > 0 ? '单次最多导入 ' + BATCH_MAX_PHOTOS + ' 张，超出部分未导入' : '',
      true
    );
  }

  private appendUrisToBatch(uris: string[]): void {
    const existing = this.batchItems.map((item: BatchPhotoState) => item.uri);
    const merged = mergeBatchUris(existing, uris, BATCH_MAX_PHOTOS);
    if (merged.added.length === 0) {
      if (merged.truncatedCount > 0) this.message = '单组最多 ' + BATCH_MAX_PHOTOS + ' 张照片';
      else if (merged.duplicateCount > 0) this.message = '所选照片已在当前组中';
      return;
    }
    const active = this.activeItem();
    const inheritMaterials = this.syncAll && !!active && hasBatchMaterials(active);
    const inheritTone = this.syncAll && !!active && hasBatchTone(active);
    const inheritBorder = this.syncAll && !!active ? active.borderId : '';
    const addedItems: BatchPhotoState[] = [];
    for (const uri of merged.added) {
      let name = 'photo';
      try { name = new fileUri.FileUri(uri).name; } catch (_) {}
      const item = createBatchPhoto('p-' + (++this.batchSequence), uri, name, DEFAULT_PAPER);
      if (inheritMaterials && active) {
        item.film = active.film;
        item.paper = active.paper;
        item.lastColorPaper = active.lastColorPaper;
        item.values = [0, active.values[1], active.values[2], active.values[3]];
        item.dirty = true;
      }
      if (inheritTone && active) {
        item.tone = active.tone.slice();
        item.dirty = true;
      }
      if (inheritBorder) {
        item.borderId = inheritBorder;
        item.dirty = true;
      }
      addedItems.push(item);
    }
    this.batchItems = this.batchItems.concat(addedItems);
    this.bumpBatch();
    if (active && !this.baseThumbs.has(active.id) && this.original) {
      const thumb = this.scaleThumbFromPixelMap(this.original, 200);
      if (thumb) this.setThumb(this.baseThumbs, active.id, thumb);
    }
    this.updateActiveLookThumb();
    void this.enqueueThumbs(addedItems, false);
    this.scheduleBatchPreload(250);

    const hints: string[] = [];
    if (merged.duplicateCount > 0) hints.push('已跳过 ' + merged.duplicateCount + ' 张重复照片');
    if (merged.truncatedCount > 0) hints.push('单组最多 ' + BATCH_MAX_PHOTOS + ' 张');
    if (hints.length > 0) this.showTransientMessage(hints.join('，'));
  }

  private async switchToPhoto(index: number): Promise<void> {
    if (index === this.activeIndex && this.hasStagePhoto() && this.stagePhotoId === this.batchItems[index]?.id) return;
    if (index < 0 || index >= this.batchItems.length) return;
    if (this.exportAttempt || this.exportModalState === 'running' || this.exportModalState === 'ready' || this.exportModalState === 'waitingGrant') return;
    await this.loadActiveBatchItem(index);
  }

  private async restoreCachedBatchItem(
    index: number,
    item: BatchPhotoState,
    cached: CachedPhotoEntry,
    stashedPrev: CachedPhotoEntry | undefined,
    revision: number,
    noticeAfterLoad: string,
    startedAt: number
  ): Promise<void> {
    const targetId = item.id;
    item.linear = cached.linear;
    item.widthPx = cached.widthPx;
    item.heightPx = cached.heightPx;
    item.rawRotation = cached.rawRotation;
    item.failedLoad = false;
    item.warning = cached.warning;

    if (item.pendingCropRatio.length > 0) {
      const totalRotation = (cached.rawRotation + item.geometry.angle) % 360;
      const sideways = totalRotation % 180 !== 0;
      const aspect = sideways ? cached.heightPx / cached.widthPx : cached.widthPx / cached.heightPx;
      const baseGeom: PhotoGeometry = {
        angle: item.geometry.angle, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1
      };
      item.geometry = selectRatio(baseGeom, item.pendingCropRatio, aspect);
      item.pendingCropRatio = '';
    }

    const nextGeometry = clonePhotoGeometry(item.geometry);
    const expected = this.expectedKeysForItem(item);
    const wantGeomKey = expected.geometryKey;
    const wantRenderKey = expected.renderKey;
    const wantToneOnlyKey = expected.toneOnlyKey;
    const border = this.borders.find((b: FrameBorder) => b.id === item.borderId) ?? NO_FRAME;
    const cachedOverlay = border.width > 0 ? this.borderOverlayCache.get(border.id) : undefined;
    if (cachedOverlay) {
      this.borderOverlayLru.touch(border.id, estimatePixelMapBytes(border.width, border.height));
    }

    const finalHit = isFinalLayerReady(item, this.snapshotForCachedEntry(cached), expected);

    let nextCroppedOriginal: image.PixelMap | undefined = undefined;
    let nextPreview: image.PixelMap | undefined = undefined;
    let nextCroppedPreview: image.PixelMap | undefined = undefined;
    let nextTonedFull: image.PixelMap | undefined = undefined;
    let nextCroppedToned: image.PixelMap | undefined = undefined;
    let nextFramed: image.PixelMap | undefined = undefined;
    let previewHit = false;
    let toneHit = false;
    let framedHit = false;
    let needsRender = false;
    let needsTone = false;
    let needsOverlayLoad = false;
    let stagePreviewKey = '';
    let stageToneKey = '';
    let stageFramedKey = '';

    if (finalHit) {
      // Fast path for fully precomputed (including compacted) entries: keep exact final display layer with zero re-render.
      if (wantGeomKey === 'full') {
        cached.croppedOriginal?.release();
      } else if (cached.croppedOriginal && cached.croppedOriginalKey === wantGeomKey) {
        nextCroppedOriginal = cached.croppedOriginal;
      } else {
        cached.croppedOriginal?.release();
        if (cached.original) {
          try { nextCroppedOriginal = editedPhoto(cached.original, nextGeometry); } catch (_) {}
        }
      }

      if (wantRenderKey) {
        previewHit = true;
        stagePreviewKey = wantRenderKey;
        if (cached.preview && cached.previewKey === wantRenderKey) {
          nextPreview = cached.preview;
        } else {
          cached.preview?.release();
        }
        if (wantGeomKey !== 'full' && cached.croppedPreview &&
          cached.croppedPreviewKey === (wantRenderKey + '|' + wantGeomKey)) {
          nextCroppedPreview = cached.croppedPreview;
        } else {
          cached.croppedPreview?.release();
        }
      } else {
        cached.preview?.release();
        cached.croppedPreview?.release();
      }

      if (expected.tonedFullKey) {
        toneHit = true;
        stageToneKey = expected.tonedFullKey;
        if (cached.tonedFull && cached.tonedFullKey === expected.tonedFullKey) {
          nextTonedFull = cached.tonedFull;
        } else {
          cached.tonedFull?.release();
        }
        if (wantGeomKey !== 'full' && cached.croppedToned &&
          cached.croppedTonedKey === (expected.tonedFullKey + '|' + wantGeomKey)) {
          nextCroppedToned = cached.croppedToned;
        } else {
          cached.croppedToned?.release();
        }
      } else {
        cached.tonedFull?.release();
        cached.croppedToned?.release();
      }

      if (expected.framedKey && cached.framed && cached.framedKey === expected.framedKey) {
        nextFramed = cached.framed;
        framedHit = true;
        stageFramedKey = expected.framedKey;
        if (border.width > 0 && !cachedOverlay) needsOverlayLoad = true;
      } else {
        cached.framed?.release();
      }
    } else {
      // Partial hit (uncompacted entry or JPG with original only): recover JPG input if needed and reuse valid layers.
      if (!cached.input && cached.original && !cached.originalFromDisk && !cached.linear && cached.rawRotation === 0) {
        try { cached.input = this.extractRgbaBuffer(cached.original); } catch (_) {}
      }

      if (wantGeomKey === 'full') {
        cached.croppedOriginal?.release();
      } else if (cached.croppedOriginal && cached.croppedOriginalKey === wantGeomKey) {
        nextCroppedOriginal = cached.croppedOriginal;
      } else {
        cached.croppedOriginal?.release();
        if (cached.original) {
          try {
            nextCroppedOriginal = editedPhoto(cached.original, nextGeometry);
          } catch (_) {
            nextCroppedOriginal = undefined;
          }
        }
      }

      if (wantRenderKey && cached.preview && cached.previewKey === wantRenderKey) {
        previewHit = true;
        stagePreviewKey = wantRenderKey;
        nextPreview = cached.preview;
        if (wantGeomKey === 'full') {
          cached.croppedPreview?.release();
        } else if (cached.croppedPreview && cached.croppedPreviewKey === (wantRenderKey + '|' + wantGeomKey)) {
          nextCroppedPreview = cached.croppedPreview;
        } else {
          cached.croppedPreview?.release();
          try {
            nextCroppedPreview = editedPhoto(nextPreview, nextGeometry);
          } catch (_) {
            nextCroppedPreview = undefined;
          }
        }
      } else {
        cached.preview?.release();
        cached.croppedPreview?.release();
      }

      needsRender = wantRenderKey.length > 0 && !previewHit;
      const baseKey = previewHit ? wantRenderKey : 'orig';
      const wantFullToneKey = !needsRender ? tonedCacheKey(baseKey, wantToneOnlyKey) : '';
      if (wantFullToneKey && cached.tonedFull && cached.tonedFullKey === wantFullToneKey) {
        toneHit = true;
        stageToneKey = wantFullToneKey;
        nextTonedFull = cached.tonedFull;
        if (wantGeomKey === 'full') {
          cached.croppedToned?.release();
        } else if (cached.croppedToned && cached.croppedTonedKey === (wantFullToneKey + '|' + wantGeomKey)) {
          nextCroppedToned = cached.croppedToned;
        } else {
          cached.croppedToned?.release();
          try {
            nextCroppedToned = editedPhoto(nextTonedFull, nextGeometry);
          } catch (_) {
            nextCroppedToned = undefined;
          }
        }
      } else {
        cached.tonedFull?.release();
        cached.croppedToned?.release();
      }

      needsTone = !needsRender && wantToneOnlyKey.length > 0 && !toneHit;
      const frameBaseKey = toneHit ? wantFullToneKey : baseKey;
      const borderFilmName = this.borderFilm(previewHit ? item.film : '');
      const wantFramedKey = framedCacheKey(frameBaseKey, wantGeomKey, item.borderId, borderFilmName, expected.framingKey);
      if (!item.borderId) {
        cached.framed?.release();
      } else if (cached.framed && cached.framedKey === wantFramedKey) {
        nextFramed = cached.framed;
        framedHit = true;
        stageFramedKey = wantFramedKey;
        if (border.width > 0 && !cachedOverlay) needsOverlayLoad = true;
      } else {
        cached.framed?.release();
        if (border.width === 0 || cachedOverlay) {
          const framing = item.borderFramings.get(this.framingKey(border, nextGeometry.angle));
          const fullPhotoMap = nextTonedFull ?? nextPreview ?? cached.original;
          const basePhotoMap = nextCroppedToned ?? nextTonedFull ?? nextCroppedPreview ?? nextPreview ??
            nextCroppedOriginal ?? cached.original;
          const borderSrc = framing ? fullPhotoMap : basePhotoMap;
          if (borderSrc) {
            try {
              nextFramed = composeBorder(borderSrc, border, cachedOverlay,
                borderFilmName, 0, framing);
              if (nextFramed) stageFramedKey = wantFramedKey;
            } catch (_) {
              nextFramed = undefined;
            }
          }
        } else {
          needsOverlayLoad = true;
        }
      }
    }

    // Compact previous active photo before stashing so inactive cache stays <= ~7.3 MB/photo.
    if (stashedPrev) {
      const prevItem = this.batchItems.find((e: BatchPhotoState) => e.id === stashedPrev.id);
      if (prevItem) this.compactCachedEntry(stashedPrev, prevItem);
      this.stashEntryIntoCache(stashedPrev, targetId);
    }

    this.stagePhotoId = targetId;
    this.stageGeometryKey = wantGeomKey;
    this.stagePreviewKey = stagePreviewKey;
    this.stageToneKey = stageToneKey;
    this.stageFramedKey = stageFramedKey;
    this.activeIndex = index;
    this.sourceUri = item.uri;
    this.sourceName = item.name;
    this.film = item.film;
    this.paper = item.paper;
    this.lastColorPaper = item.lastColorPaper;
    this.values = item.values.slice();
    this.tone = item.tone.slice();
    this.goodTone = toneHit ? item.tone.slice() : DEFAULT_TONE_VALUES.slice();
    this.toneVersion++;
    this.toneDragging = false;
    this.toneRendering = false;
    this.borderId = item.borderId;
    this.geometry = nextGeometry;
    this.borderFramings.clear();
    item.borderFramings.forEach((value: BorderFraming, key: string) => this.borderFramings.set(key, value));
    if (this.tab === 1 && this.filmProfile(this.film).reversal) this.tab = 0;

    this.input = cached.input;
    this.linear = cached.linear;
    this.widthPx = cached.widthPx;
    this.heightPx = cached.heightPx;
    this.rawRotation = cached.rawRotation;
    this.original = cached.original;
    this.stageOriginalFromDisk = cached.originalFromDisk === true;
    this.croppedOriginal = nextCroppedOriginal;
    this.preview = nextPreview;
    this.croppedPreview = nextCroppedPreview;
    this.tonedFull = nextTonedFull;
    this.croppedToned = nextCroppedToned;
    this.framed = nextFramed;
    this.borderOverlay = cachedOverlay;

    if (previewHit) {
      this.goodFilm = item.film;
      this.goodPaper = item.paper;
      this.goodValues = item.values.slice();
      this.matched = true;
    } else {
      this.goodFilm = '';
      this.goodPaper = '';
      this.goodValues = DEFAULT_BATCH_VALUES.slice();
      this.matched = !needsRender;
    }
    this.retryFilm = '';
    this.retryPaper = '';
    this.retryValues = [];
    this.compare = false;
    this.resetZoom();
    this.dirty = item.dirty;
    this.importing = false;
    this.busy = false;
    this.message = noticeAfterLoad || item.warning;
    this.spillColdEntriesToDisk(this.preloadGen);
    this.evictPhotoCacheIfNeeded(targetId);

    if (!this.baseThumbs.has(targetId) && cached.original) {
      const thumb = this.scaleThumbFromPixelMap(cached.original, 200);
      if (thumb) this.setThumb(this.baseThumbs, targetId, thumb);
    }
    this.updateMaterialOrderHint();
    this.borderSourceRevision++;
    this.bumpBatch();
    AppLog.record('switch cache hit index=' + index + ' dir=' + this.browseDirection + ' finalHit=' + finalHit +
      ' compacted=' + cached.compacted + ' previewHit=' + previewHit +
      ' toneHit=' + toneHit + ' framedHit=' + framedHit + ' ms=' + (Date.now() - startedAt));

    if (needsOverlayLoad && item.borderId) {
      const overlay = await this.getOrLoadBorderOverlay(border);
      if (this.currentImport(revision) && this.stagePhotoId === targetId && this.borderId === item.borderId) {
        this.borderOverlay = overlay;
        if (!this.framed && overlay && (this.borderBase() || this.original)) {
          const base = this.borderBase() ?? this.original!;
          const full = this.effectiveFull() ?? this.original!;
          this.replaceFrame(base, full, previewHit ? this.film : '');
          this.borderSourceRevision++;
        }
      }
    }

    if (this.editorActive && this.activeItem()?.id === targetId && this.currentImport(revision)) {
      if (needsRender) {
        await this.process(item.dirty);
        if (this.editorActive && this.activeItem()?.id === targetId && this.currentImport(revision)) {
          AppLog.record('switch cache settled index=' + index + ' totalMs=' + (Date.now() - startedAt));
        }
      } else if (needsTone) {
        await this.processTone(item.dirty);
        if (this.editorActive && this.activeItem()?.id === targetId && this.currentImport(revision)) {
          AppLog.record('switch cache settled index=' + index + ' totalMs=' + (Date.now() - startedAt));
        }
      } else {
        this.updateActiveLookThumb();
        if (!this.input || !this.original || this.stageOriginalFromDisk || (wantGeomKey !== 'full' && !this.croppedOriginal)) {
          this.scheduleSilentActiveHydration(60);
        }
      }
      if (cached.linear && this.editorActive && this.activeItem()?.id === targetId) {
        this.scheduleRawPredecode(350);
      }
      this.scheduleBatchPreload(120);
    }
  }

  private async loadActiveBatchItem(index: number, noticeAfterLoad: string = '',
    forceClearNative: boolean = false): Promise<void> {
    if (!this.assets || index < 0 || index >= this.batchItems.length) return;
    const startedAt = Date.now();
    const item = this.batchItems[index];
    const targetId = item.id;
    const revision = ++this.importRevision;
    if (!forceClearNative && this.stagePhotoId && this.stagePhotoId !== targetId) {
      this.browseDirection = resolveBrowseDirection(this.activeIndex, index);
      this.previousActiveIndex = this.activeIndex;
      this.recentPhotoId = this.stagePhotoId;
    } else if (forceClearNative) {
      this.browseDirection = 0;
      this.previousActiveIndex = -1;
      this.recentPhotoId = '';
    }
    const wantRenderKey = hasBatchMaterials(item) ? renderCacheKey(item.film, item.paper, item.values) : '';
    const canJoinRender = this.renderPrecomputeActiveId === targetId &&
      wantRenderKey.length > 0 &&
      this.renderPrecomputeTargetKey === wantRenderKey &&
      !!this.renderPrecomputePromise;
    const canJoinDecode = this.decodeInFlight.has(targetId);
    const keepId = (canJoinDecode || canJoinRender) ? targetId : undefined;
    this.cancelBatchPreload(keepId);
    this.cancelActiveHydration();
    this.clearTransientMessageTimer();
    this.stopPreview(false);
    this.cancelRawPredecode();
    this.borderRequest++;
    this.borderLoading = false;
    this.hideFan();
    this.cropOpen = false;
    this.framingOpen = false;

    // Fast path 0: if target photo is already in cache and its matching film render is in-flight, wait briefly to reuse it.
    if (canJoinRender && this.renderPrecomputePromise) {
      const joinRender = this.renderPrecomputePromise;
      this.rendering = true;
      this.message = '正在冲印';
      try {
        await joinRender;
      } finally {
        if (revision === this.importRevision) {
          this.rendering = false;
          if (this.message === '正在冲印') this.message = '';
        }
      }
      if (!this.currentImport(revision)) return;
    }

    const stashedPrev = this.stagePhotoId && this.stagePhotoId !== targetId
      ? this.buildCurrentStageEntry()
      : undefined;

    // Fast path 1: immediate memory cache hit (zero re-decode, zero "正在导入" flash).
    const cachedHit = this.photoCache.get(targetId);
    if (cachedHit) {
      this.photoCache.delete(targetId);
      this.photoCacheLru.remove(targetId);
      if (!cachedHit.original && cachedHit.input && !cachedHit.linear && cachedHit.rawRotation === 0) {
        try {
          cachedHit.original = orientedPixelMap(cachedHit.input, cachedHit.widthPx, cachedHit.heightPx, 0);
        } catch (_) {}
      }
      const canUseCached = isFinalLayerReady(item, this.snapshotForCachedEntry(cachedHit), this.expectedKeysForItem(item)) ||
        (!!cachedHit.input && hasBatchMaterials(item)) ||
        (!!cachedHit.original && (!!cachedHit.input || (!cachedHit.originalFromDisk && !cachedHit.linear && cachedHit.rawRotation === 0)));
      if (canUseCached) {
        if (!stashedPrev && this.stagePhotoId !== targetId) {
          this.releaseStageMaps();
        }
        await this.restoreCachedBatchItem(index, item, cachedHit, stashedPrev, revision, noticeAfterLoad, startedAt);
        return;
      }
      this.releaseOrDeferCachedEntry(targetId, cachedHit);
    }

    // Fast path 1b: disk preview cache hit (~18 ms JPEG decode, zero re-render / zero "正在导入" flash).
    const diskHit = this.diskPreviewCache.get(targetId);
    if (diskHit) {
      const expected = this.expectedKeysForItem(item);
      if (isFinalLayerReady(item, this.snapshotForDiskEntry(diskHit), expected)) {
        const hydrated = await this.loadDiskCachedEntry(diskHit);
        if (!this.currentImport(revision)) {
          if (hydrated) this.releaseCachedEntry(hydrated);
          return;
        }
        if (hydrated) {
          if (!stashedPrev && this.stagePhotoId !== targetId) {
            this.releaseStageMaps();
          }
          await this.restoreCachedBatchItem(index, item, hydrated, stashedPrev, revision, noticeAfterLoad, startedAt);
          return;
        }
      }
      this.removeDiskCacheEntry(targetId);
    }

    // Stash previous active stage (compacted if ready) before leaving it; otherwise release cleanly.
    if (stashedPrev) {
      this.detachStageWithoutRelease();
      const prevItem = this.batchItems.find((e: BatchPhotoState) => e.id === stashedPrev.id);
      if (prevItem) this.compactCachedEntry(stashedPrev, prevItem);
      this.stashEntryIntoCache(stashedPrev, targetId);
    } else {
      this.releaseStageMaps();
    }

    this.activeIndex = index;
    this.sourceUri = item.uri;
    this.sourceName = item.name;
    this.film = item.film;
    this.paper = item.paper;
    this.lastColorPaper = item.lastColorPaper;
    this.values = item.values.slice();
    this.tone = item.tone.slice();
    this.goodTone = DEFAULT_TONE_VALUES.slice();
    this.toneVersion++;
    this.toneDragging = false;
    this.toneRendering = false;
    this.borderId = item.borderId;
    this.geometry = clonePhotoGeometry(item.geometry);
    this.borderFramings.clear();
    item.borderFramings.forEach((value: BorderFraming, key: string) => this.borderFramings.set(key, value));
    if (this.tab === 1 && this.filmProfile(this.film).reversal) this.tab = 0;

    this.goodFilm = '';
    this.goodPaper = '';
    this.goodValues = DEFAULT_BATCH_VALUES.slice();
    this.retryFilm = '';
    this.retryPaper = '';
    this.retryValues = [];
    this.compare = false;
    this.resetZoom();
    this.dirty = item.dirty;
    this.matched = !hasBatchMaterials(item);

    // Fast path 2: join an in-flight background decode instead of starting a duplicate decode.
    const inFlight = this.decodeInFlight.get(targetId);
    if (inFlight) {
      this.busy = true;
      this.importing = true;
      this.message = '正在导入';
      await inFlight;
      if (!this.currentImport(revision)) return;
      const warmed = this.photoCache.get(targetId);
      if (warmed) {
        this.photoCache.delete(targetId);
        this.photoCacheLru.remove(targetId);
        if (!warmed.original && warmed.input && !warmed.linear && warmed.rawRotation === 0) {
          try {
            warmed.original = orientedPixelMap(warmed.input, warmed.widthPx, warmed.heightPx, 0);
          } catch (_) {}
        }
        const canUseWarmed = this.hasAnyCachedPixelMap(warmed) ||
          (!!warmed.input && hasBatchMaterials(item));
        if (canUseWarmed) {
          await this.restoreCachedBatchItem(index, item, warmed, undefined, revision, noticeAfterLoad, startedAt);
          return;
        }
        this.releaseOrDeferCachedEntry(targetId, warmed);
      }
    }

    this.busy = true;
    this.importing = true;
    this.message = '正在导入';
    const operation = nativeEngine.beginOperation();
    this.importOperation = operation;
    let imported = false;
    let raw = false;
    try {
      const knownPhoto = isKnownPhotoFilename(item.name);
      const knownRaw = isKnownRawFilename(item.name);
      await resourceCleanup;
      if (!this.currentImport(revision)) return;
      if (forceClearNative || !this.isBatch()) {
        await taskpool.execute(new taskpool.Task(clearNativeResources, false));
        if (!this.currentImport(revision)) return;
      }
      AppLog.record('import start index=' + index);
      const cacheDir = (this.getUIContext().getHostContext() as common.UIAbilityContext).cacheDir;
      const file = fs.openSync(item.uri, fs.OpenMode.READ_ONLY);
      let frame: RawFrame;
      let rotation = 0;
      try {
        if (knownPhoto) {
          frame = await this.readPhoto(file.fd, true, () => !this.currentImport(revision));
        } else {
          try {
            frame = await taskpool.execute(new taskpool.Task(decodeRaw, file.fd, cacheDir, operation)) as RawFrame;
            raw = true;
            AppLog.record('RAW decoded bytes=' + fs.statSync(file.fd).size + ' ' + (frame.rawInfo ?? ''));
          } catch (err) {
            if (!this.currentImport(revision)) return;
            const rawReason = (err as BusinessError).message ?? String(err);
            if (keepsRawReason(knownRaw, rawReason)) throw new Error(rawReason);
            frame = await this.readPhoto(file.fd, true, () => !this.currentImport(revision));
          }
        }
        if (!this.currentImport(revision)) return;
        if (raw && frame.displayPixels) {
          rotation = await rawPreviewRotation(file.fd, frame.displayPixels, frame.width, frame.height);
        }
      } finally { fs.closeSync(file); }
      if (!this.currentImport(revision)) return;
      const w = frame.width, h = frame.height;
      if (raw && !frame.displayPixels) throw new Error('RAW 预览数据缺失');
      const buf = frame.displayPixels ?? frame.pixels;
      const original = orientedPixelMap(buf, w, h, rotation);

      item.linear = raw;
      item.widthPx = w;
      item.heightPx = h;
      item.rawRotation = rotation;
      item.failedLoad = false;
      item.warning = frame.warning ?? '';
      if (item.pendingCropRatio.length > 0) {
        const totalRotation = (rotation + item.geometry.angle) % 360;
        const sideways = totalRotation % 180 !== 0;
        const aspect = sideways ? h / w : w / h;
        const baseGeom: PhotoGeometry = {
          angle: item.geometry.angle, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1
        };
        item.geometry = selectRatio(baseGeom, item.pendingCropRatio, aspect);
        item.pendingCropRatio = '';
        this.geometry = clonePhotoGeometry(item.geometry);
      }

      if (!this.baseThumbs.has(item.id)) {
        const thumb = this.scaleThumbFromPixelMap(original, 200);
        if (thumb) this.setThumb(this.baseThumbs, item.id, thumb);
      }

      let croppedOriginal: image.PixelMap | undefined;
      try {
        croppedOriginal = editedPhoto(original, this.geometry);
      } catch (err) {
        original.release();
        throw new Error(String(err));
      }

      let overlay: image.PixelMap | undefined;
      if (this.borderId) {
        overlay = await this.getOrLoadBorderOverlay(this.currentBorder());
        if (!this.currentImport(revision)) {
          croppedOriginal?.release();
          original.release();
          return;
        }
      }

      this.stagePhotoId = targetId;
      this.stageGeometryKey = geometryCacheKey(this.geometry);
      this.stagePreviewKey = '';
      this.stageFramedKey = '';
      this.input = frame.pixels;
      this.linear = raw;
      this.widthPx = w;
      this.heightPx = h;
      this.rawRotation = rotation;
      this.original = original;
      this.croppedOriginal = croppedOriginal;
      this.borderOverlay = overlay;
      if (!hasBatchMaterials(item) && this.borderId && (overlay || this.currentBorder().width === 0)) {
        this.replaceFrame(croppedOriginal ?? original, original, '');
      }
      this.updateMaterialOrderHint();
      this.borderSourceRevision++;
      this.bumpBatch();
      AppLog.record((raw ? 'import RAW complete ' : 'import photo complete ') +
        (rotation ? h + 'x' + w + ' rotation=' + rotation : w + 'x' + h));
      this.message = noticeAfterLoad || item.warning;
      imported = true;
    } catch (err) {
      if (!this.currentImport(revision)) return;
      item.failedLoad = true;
      this.bumpBatch();
      const reason = (err as BusinessError).message ?? String(err);
      this.message = rawDecodeHint(reason) ||
        (this.isBatch() ? '无法处理这张照片，请切换其他照片或移出本组' : '无法处理这张照片，请选择其他照片');
      AppLog.failure('import', err as BusinessError); console.error('SpektraLab import: ' + String(err));
    } finally {
      nativeEngine.endOperation(operation);
      if (this.importOperation === operation) this.importOperation = 0;
      if (revision === this.importRevision) {
        this.importing = false;
        this.busy = false;
      }
      if (!this.editorActive) this.releaseNativeResources();
    }

    if (imported && this.editorActive && this.activeItem()?.id === targetId) {
      if (hasBatchMaterials(item)) {
        await this.process(item.dirty);
      } else if (hasBatchTone(item)) {
        await this.processTone(item.dirty);
      } else {
        this.updateActiveLookThumb();
      }
      if (this.editorActive && this.activeItem()?.id === targetId && this.currentImport(revision)) {
        AppLog.record('switch cold complete index=' + index + ' dir=' + this.browseDirection + ' ms=' + (Date.now() - startedAt));
      }
      if (raw && this.editorActive && this.activeItem()?.id === targetId) {
        this.scheduleRawPredecode(350);
      }
      this.scheduleBatchPreload(120);
    }
  }

  private openSyncSheet(sourceIndex: number, explicitTargets?: number[]): void {
    if (sourceIndex < 0 || sourceIndex >= this.batchItems.length) return;
    const targets: number[] = [];
    if (explicitTargets && explicitTargets.length > 0) {
      for (const idx of explicitTargets) {
        if (idx >= 0 && idx < this.batchItems.length && idx !== sourceIndex && !targets.includes(idx)) {
          targets.push(idx);
        }
      }
    } else {
      for (let i = 0; i < this.batchItems.length; i++) {
        if (i !== sourceIndex) targets.push(i);
      }
    }
    if (targets.length === 0) return;
    this.syncSourceIndex = sourceIndex;
    this.syncTargetIndices = targets;
    this.syncTargetDescription = explicitTargets ? '已选 ' + targets.length + ' 张' : '其余 ' + targets.length + ' 张';
    this.syncSheetOpen = true;
  }

  private async applySelectiveSync(options: SyncOptions): Promise<void> {
    const source = this.batchItems[this.syncSourceIndex];
    this.syncSheetOpen = false;
    if (!source) return;
    this.cancelBatchPreload();
    let activeChanged = false;
    let changedCount = 0;
    const dropPreview = options.materials || options.effects || options.exposure;
    for (const idx of this.syncTargetIndices) {
      const target = this.batchItems[idx];
      if (!target) continue;
      if (applySyncFromSource(source, target, options, selectRatio)) {
        changedCount++;
        this.invalidateLookThumb(target.id);
        this.invalidateCachedDerived(target.id, dropPreview, true, options.cropRatio, options.tone);
        if (idx === this.activeIndex) activeChanged = true;
      }
    }
    this.bumpBatch();
    if (activeChanged) await this.reloadActiveStateFromItem();
    else if (changedCount > 0 && this.isBatch()) this.scheduleBatchPreload(220);
    this.showTransientMessage(changedCount > 0
      ? '已应用到 ' + changedCount + ' 张照片'
      : '目标照片已是相同设置');
  }

  private async reloadActiveStateFromItem(): Promise<void> {
    const active = this.activeItem();
    if (!active || !this.hasStagePhoto()) return;
    const request = ++this.materialRequest;
    const targetId = active.id;
    if (!this.original || this.stageOriginalFromDisk || (hasBatchMaterials(active) && !this.input)) {
      const ok = await this.ensureActiveStageHydrated({
        needInput: hasBatchMaterials(active),
        needOriginal: true
      });
      if (!ok || !this.editorActive || this.stagePhotoId !== targetId || request !== this.materialRequest) return;
    }
    if (!this.original || this.stageOriginalFromDisk) return;
    this.stopPreview(false);
    this.toneVersion++;
    this.toneDragging = false;
    this.toneRendering = false;
    this.borderRequest++;
    this.borderLoading = false;

    this.film = active.film;
    this.paper = active.paper;
    this.lastColorPaper = active.lastColorPaper;
    this.values = active.values.slice();
    this.tone = active.tone.slice();
    this.goodTone = DEFAULT_TONE_VALUES.slice();
    this.geometry = clonePhotoGeometry(active.geometry);
    this.stageGeometryKey = geometryCacheKey(this.geometry);
    this.borderFramings.clear();
    active.borderFramings.forEach((value: BorderFraming, key: string) => this.borderFramings.set(key, value));
    if (this.tab === 1 && this.filmProfile(this.film).reversal) this.tab = 0;

    const oldCropOrig = this.croppedOriginal;
    this.croppedOriginal = editedPhoto(this.original, this.geometry);
    oldCropOrig?.release();

    const oldTonedFull = this.tonedFull;
    const oldCroppedToned = this.croppedToned;
    this.tonedFull = undefined;
    this.croppedToned = undefined;
    this.stageToneKey = '';
    oldTonedFull?.release();
    oldCroppedToned?.release();

    this.borderOverlay = undefined;
    this.borderId = active.borderId;
    if (this.borderId) {
      try {
        this.borderOverlay = await this.getOrLoadBorderOverlay(this.currentBorder());
      } catch (_) {}
    }

    this.dirty = active.dirty;
    this.borderSourceRevision++;
    if (hasBatchMaterials(active)) {
      await this.process(active.dirty);
    } else {
      const oldPrev = this.preview;
      const oldCropPrev = this.croppedPreview;
      this.preview = undefined;
      this.croppedPreview = undefined;
      this.stagePreviewKey = '';
      oldPrev?.release();
      oldCropPrev?.release();
      this.goodFilm = '';
      this.goodPaper = '';
      this.goodValues = DEFAULT_BATCH_VALUES.slice();
      this.matched = true;
      if (hasBatchTone(active)) {
        await this.processTone(active.dirty);
      } else {
        this.replaceFrame(this.croppedOriginal ?? this.original, this.original, '');
        this.updateActiveLookThumb();
        if (this.isBatch()) this.scheduleBatchPreload(220);
      }
    }
  }

  private async resetBatchItem(index: number): Promise<void> {
    const item = this.batchItems[index];
    if (!item) return;
    if (index === this.activeIndex && (!this.original || this.stageOriginalFromDisk) && this.hasStagePhoto()) {
      const request = ++this.materialRequest;
      const targetId = item.id;
      const ok = await this.ensureActiveStageHydrated({ needOriginal: true });
      if (!ok || !this.editorActive || this.stagePhotoId !== targetId || request !== this.materialRequest) return;
    } else if (index === this.activeIndex) {
      this.materialRequest++;
    }
    resetBatchPhoto(item, DEFAULT_PAPER);
    this.invalidateLookThumb(item.id);
    this.invalidateCachedDerived(item.id, true, true, true, true);
    if (index === this.activeIndex) {
      this.toneVersion++;
      this.toneDragging = false;
      this.toneRendering = false;
      this.tone = DEFAULT_TONE_VALUES.slice();
      this.goodTone = DEFAULT_TONE_VALUES.slice();
      this.stageToneKey = '';
      const oldTonedFull = this.tonedFull;
      const oldCroppedToned = this.croppedToned;
      this.tonedFull = undefined;
      this.croppedToned = undefined;
      oldTonedFull?.release();
      oldCroppedToned?.release();
      this.resetBorder();
      this.resetGeometry();
      void this.clearMaterials(false);
      this.dirty = false;
      this.borderSourceRevision++;
    }
    this.bumpBatch();
  }

  private removeBatchItems(indices: number[]): void {
    if (indices.length === 0 || this.batchItems.length === 0) return;
    const removedSet = new Set<number>();
    for (const idx of indices) {
      if (idx >= 0 && idx < this.batchItems.length) removedSet.add(idx);
    }
    if (removedSet.size === 0) return;
    const nextIdx = nextActiveIndexAfterRemoval(this.activeIndex, this.batchItems.length, indices);
    const activeRemoved = removedSet.has(this.activeIndex);
    const remaining: BatchPhotoState[] = [];
    for (let i = 0; i < this.batchItems.length; i++) {
      if (removedSet.has(i)) {
        this.clearItemThumbs(this.batchItems[i].id);
        this.removePhotoCacheEntry(this.batchItems[i].id);
      } else {
        remaining.push(this.batchItems[i]);
      }
    }
    this.batchItems = remaining;
    if (nextIdx < 0 || remaining.length === 0) {
      this.overviewOpen = false;
      this.closePhoto();
      return;
    }
    if (activeRemoved) {
      this.releaseStageMaps();
    }
    this.previousActiveIndex = -1;
    this.browseDirection = 0;
    this.recentPhotoId = '';
    this.filmstripVisibleRange = undefined;
    this.overviewVisibleRange = undefined;
    this.activeIndex = nextIdx;
    this.bumpBatch();
    if (activeRemoved) void this.loadActiveBatchItem(nextIdx);
    else if (this.isBatch()) this.scheduleBatchPreload(200);
  }

  private stopPreview(restore: boolean): void {
    const wasRendering = this.rendering;
    this.version++;
    nativeEngine.cancelOperation(this.previewOperation);
    this.rendering = false;
    if (!wasRendering) return;
    if (restore) {
      this.film = this.goodFilm;
      this.paper = this.goodPaper;
      this.values = this.goodValues.slice();
      this.matched = true;
    }
    if (this.message === '正在冲印') this.message = '';
    AppLog.record('render cancelled');
  }

  private async process(markDirty: boolean = true): Promise<void> {
    this.cancelBatchPreload();
    this.cancelActiveDerivedHydration();
    this.version++;
    nativeEngine.cancelOperation(this.previewOperation);
    if (!this.stagePhotoId || (!this.hasStagePhoto() && !this.input) || !this.hasMaterials()) return;
    this.matched = false;
    this.rendering = true;
    this.message = '正在冲印';
    this.previewMarkDirty = markDirty;
    if (this.renderInFlight) return;
    this.renderInFlight = true;
    while (this.editorActive && this.rendering && this.stagePhotoId && this.hasMaterials()) {
      const version = this.version;
      if (!this.input) {
        const ok = await this.ensureActiveStageHydrated({ needInput: true, needOriginal: true }).catch(() => false);
        if (version !== this.version) continue;
        if (!ok || !this.editorActive || !this.rendering || !this.input || !this.hasMaterials()) {
          if (this.message === '正在冲印') this.message = '';
          break;
        }
      }
      const markDirtyForRender = this.previewMarkDirty;
      const sentValues = this.values.slice();
      const operation = nativeEngine.beginOperation();
      this.previewOperation = operation;
      AppLog.record('render ' + this.film + ' ' + this.paper);
      try {
        const next = await this.pixels(this.input, this.widthPx, this.heightPx, this.linear, this.film, this.paper, operation);
        if (version !== this.version) {
          await next.release();
          AppLog.record('render superseded');
          continue;
        }
        let cropped: image.PixelMap | undefined;
        let nextToned: image.PixelMap | undefined;
        let nextCroppedToned: image.PixelMap | undefined;
        const sentTone = this.tone.slice();
        try {
          cropped = editedPhoto(next, this.geometry);
          if (hasToneAdjustments(sentTone)) {
            nextToned = await this.renderToneOnPixelMap(next, sentTone);
            nextCroppedToned = editedPhoto(nextToned, this.geometry);
          }
          if (version !== this.version) {
            nextCroppedToned?.release();
            nextToned?.release();
            cropped?.release();
            next.release();
            AppLog.record('render superseded');
            continue;
          }
          const nextFull = nextToned ?? next;
          const nextBase = nextCroppedToned ?? nextToned ?? cropped ?? next;
          this.replaceFrame(nextBase, nextFull, this.film);
        } catch (err) {
          nextCroppedToned?.release();
          nextToned?.release();
          cropped?.release();
          next.release();
          throw new Error(String(err));
        }
        const old = this.preview, oldCropped = this.croppedPreview;
        const oldToned = this.tonedFull, oldCroppedToned = this.croppedToned;
        this.preview = next; this.croppedPreview = cropped;
        this.tonedFull = nextToned; this.croppedToned = nextCroppedToned;
        old?.release(); oldCropped?.release();
        oldToned?.release(); oldCroppedToned?.release();
        this.goodFilm = this.film; this.goodPaper = this.paper; this.goodValues = sentValues;
        this.goodTone = nextToned ? sentTone : DEFAULT_TONE_VALUES.slice();
        this.stagePreviewKey = renderCacheKey(this.goodFilm, this.goodPaper, sentValues);
        this.stageToneKey = nextToned ? tonedCacheKey(this.stagePreviewKey, toneCacheKey(sentTone)) : '';
        this.stageGeometryKey = geometryCacheKey(this.geometry);
        this.stageFramedKey = this.framed ? this.currentStageFramedKey() : '';
        this.borderSourceRevision++;
        AppLog.record('render complete');
        if (markDirtyForRender) this.dirty = true;
        const active = this.activeItem();
        if (active && active.uri === this.sourceUri) {
          active.dirty = this.dirty;
          if (markDirtyForRender) active.exported = false;
          this.bumpBatch();
        }
        this.updateActiveLookThumb();
        this.matched = sentValues.every((v: number, i: number) => v === this.values[i]);
        this.message = '';
      } catch (err) {
        if (version !== this.version) {
          AppLog.record('render superseded');
          continue;
        }
        this.retryFilm = this.film; this.retryPaper = this.paper; this.retryValues = this.values.slice();
        this.film = this.goodFilm; this.paper = this.goodPaper; this.values = this.goodValues.slice();
        const active = this.activeItem();
        if (active && active.uri === this.sourceUri) {
          active.film = this.goodFilm;
          active.paper = this.goodPaper;
          active.values = this.goodValues.slice();
          this.bumpBatch();
        }
        this.matched = true; this.message = '冲印失败，请重试或更换材料';
        AppLog.failure('render', err as BusinessError); console.error('SpektraLab render: ' + String(err));
      } finally {
        nativeEngine.endOperation(operation);
        this.previewOperation = 0;
      }
      break;
    }
    this.renderInFlight = false;
    this.rendering = false;
    if (!this.hasStagePhoto() || !this.editorActive) this.releaseNativeResources();
    else if (this.isBatch() && this.matched && !this.busy) this.scheduleBatchPreload(260);
  }

  private async renderToneOnPixelMap(source: image.PixelMap, tone: number[],
    priority: taskpool.Priority = taskpool.Priority.HIGH): Promise<image.PixelMap> {
    const info = source.getImageInfoSync();
    const width = info.size.width;
    const height = info.size.height;
    const rgba = new ArrayBuffer(width * height * 4);
    source.readPixelsToBufferSync(rgba);
    straightPhotoPixels(rgba, info.alphaType === image.AlphaType.PREMUL);
    const task = new taskpool.Task(renderTonedMap, rgba, width, height, 0, fullPhoto(), tone.slice());
    task.setTransferList([rgba]);
    return await taskpool.execute(task, priority) as image.PixelMap;
  }

  private async processTone(markDirty: boolean = true, duringDrag: boolean = false): Promise<void> {
    this.cancelBatchPreload();
    this.toneVersion++;
    const targetId = this.stagePhotoId;
    const needPreview = this.hasMaterials() && !this.preview;
    if ((!this.untonedFull() || this.stageOriginalFromDisk || needPreview) && this.hasStagePhoto()) {
      const ok = await this.ensureActiveStageHydrated({
        needInput: needPreview,
        needOriginal: true,
        needPreview: needPreview
      });
      if (!ok || !this.editorActive || this.stagePhotoId !== targetId) return;
    }
    if (this.hasMaterials() && !this.preview) return;
    const source = this.untonedFull();
    if (!source) return;
    if (!hasToneAdjustments(this.tone)) {
      const oldToned = this.tonedFull;
      const oldCroppedToned = this.croppedToned;
      this.tonedFull = undefined;
      this.croppedToned = undefined;
      this.goodTone = DEFAULT_TONE_VALUES.slice();
      this.stageToneKey = '';
      oldToned?.release();
      oldCroppedToned?.release();
      if (this.borderId && (this.borderBase() || this.original)) {
        const base = this.borderBase() ?? this.original!;
        const full = this.effectiveFull() ?? this.original!;
        this.replaceFrame(base, full, this.goodFilm);
      }
      this.borderSourceRevision++;
      const active = this.activeItem();
      if (active && active.uri === this.sourceUri) {
        this.dirty = active.dirty;
        this.bumpBatch();
      } else {
        this.dirty = this.hasMaterials() || this.hasGeometry() || !!this.borderId;
      }
      if (!duringDrag) {
        this.updateActiveLookThumb();
        if (this.isBatch() && !this.busy && !this.rendering) this.scheduleBatchPreload(280);
      }
      return;
    }

    if (!duringDrag) this.toneRendering = true;
    if (this.toneRenderInFlight) return;
    this.toneRenderInFlight = true;
    try {
      while (this.editorActive && this.untonedFull()) {
        if (this.hasMaterials() && !this.preview) break;
        const version = this.toneVersion;
        const sentTone = this.tone.slice();
        const activePhotoId = this.stagePhotoId;
        const basePreviewKey = this.preview && this.stagePreviewKey ? this.stagePreviewKey : 'orig';
        const baseSource = this.untonedFull()!;
        if (!hasToneAdjustments(sentTone)) {
          const oldToned = this.tonedFull;
          const oldCroppedToned = this.croppedToned;
          this.tonedFull = undefined;
          this.croppedToned = undefined;
          this.goodTone = DEFAULT_TONE_VALUES.slice();
          this.stageToneKey = '';
          oldToned?.release();
          oldCroppedToned?.release();
          if (this.borderId && (this.borderBase() || this.original)) {
            const base = this.borderBase() ?? this.original!;
            const full = this.effectiveFull() ?? this.original!;
            this.replaceFrame(base, full, this.goodFilm);
          }
          this.borderSourceRevision++;
          if (!duringDrag) this.updateActiveLookThumb();
          break;
        }
        const nextToned = await this.renderToneOnPixelMap(baseSource, sentTone);
        const currentBaseKey = this.preview && this.stagePreviewKey ? this.stagePreviewKey : 'orig';
        if (!this.editorActive || this.stagePhotoId !== activePhotoId || currentBaseKey !== basePreviewKey ||
          this.untonedFull() !== baseSource) {
          nextToned.release();
          break;
        }
        if (version !== this.toneVersion) {
          nextToned.release();
          continue;
        }
        let nextCroppedToned: image.PixelMap | undefined;
        try {
          nextCroppedToned = editedPhoto(nextToned, this.geometry);
          if (this.borderId) {
            this.replaceFrame(nextCroppedToned ?? nextToned, nextToned, this.goodFilm);
          }
        } catch (err) {
          nextCroppedToned?.release();
          nextToned.release();
          throw new Error(String(err));
        }
        const oldToned = this.tonedFull;
        const oldCroppedToned = this.croppedToned;
        this.tonedFull = nextToned;
        this.croppedToned = nextCroppedToned;
        this.goodTone = sentTone;
        this.stageToneKey = tonedCacheKey(basePreviewKey, toneCacheKey(sentTone));
        this.stageFramedKey = this.framed ? this.currentStageFramedKey() : '';
        oldToned?.release();
        oldCroppedToned?.release();
        this.borderSourceRevision++;
        if (markDirty) this.dirty = true;
        const active = this.activeItem();
        if (active && active.uri === this.sourceUri) {
          this.dirty = active.dirty;
          this.bumpBatch();
        }
        if (!duringDrag) this.updateActiveLookThumb();
        if (version === this.toneVersion) break;
      }
    } catch (err) {
      AppLog.failure('tone render', err as BusinessError);
    } finally {
      this.toneRenderInFlight = false;
      this.toneRendering = false;
      if (this.editorActive && this.isBatch() && !this.toneDragging && !this.busy && !this.rendering) {
        this.scheduleBatchPreload(280);
      }
    }
  }

  @State private wordmarkHoldProgress: number = 0;
  private wordmarkHoldTimer: number = -1;
  private wordmarkHoldStartMs: number = 0;
  private wordmarkHoldOriginX: number = 0;
  private wordmarkHoldOriginY: number = 0;
  private wordmarkHoldHintPulsed: boolean = false;
  private wordmarkSoftHaptic: boolean = false;

  private pulseWordmarkHaptic(): void {
    try {
      if (this.wordmarkSoftHaptic) {
        vibrator.startVibration(
          { type: 'preset', effectId: vibrator.HapticFeedback.EFFECT_SOFT, count: 1 },
          { usage: 'touch' }
        ).catch(() => {});
      } else {
        vibrator.startVibration({ type: 'time', duration: 10 }, { usage: 'touch' }).catch(() => {});
      }
    } catch (_) {}
  }

  private wordmarkLabColor(): string {
    const p = this.wordmarkHoldProgress;
    const r = Math.round(0xEA + (0xFF - 0xEA) * p);
    const g = Math.round(0xB6 + (0xF2 - 0xB6) * p);
    const b = Math.round(0x68 + (0xCC - 0x68) * p);
    const hex = (n: number): string => n.toString(16).padStart(2, '0');
    return '#' + hex(r) + hex(g) + hex(b);
  }

  private cancelWordmarkHold(): void {
    if (this.wordmarkHoldTimer !== -1) {
      clearInterval(this.wordmarkHoldTimer);
      this.wordmarkHoldTimer = -1;
    }
    this.wordmarkHoldStartMs = 0;
    this.wordmarkHoldHintPulsed = false;
    if (this.wordmarkHoldProgress !== 0) {
      this.getUIContext().animateTo({ duration: 180, curve: Curve.EaseOut }, () => {
        this.wordmarkHoldProgress = 0;
      });
    }
  }

  private startWordmarkHold(x: number, y: number): void {
    if (this.exportModalOpen || this.cropOpen || this.syncSheetOpen) return;
    this.cancelWordmarkHold();
    try {
      vibrator.isSupportEffect(vibrator.HapticFeedback.EFFECT_SOFT).then((ok: boolean) => {
        this.wordmarkSoftHaptic = ok;
      }).catch(() => {});
    } catch (_) {}
    this.wordmarkHoldStartMs = Date.now();
    this.wordmarkHoldOriginX = x;
    this.wordmarkHoldOriginY = y;
    this.wordmarkHoldHintPulsed = false;
    this.wordmarkHoldTimer = setInterval(() => {
      if (!this.editorActive || this.wordmarkHoldStartMs === 0) {
        this.cancelWordmarkHold();
        return;
      }
      const elapsed = Date.now() - this.wordmarkHoldStartMs;
      this.wordmarkHoldProgress = computeWordmarkHoldProgress(elapsed);
      if (shouldPulseWordmarkHoldHint(elapsed, this.wordmarkHoldHintPulsed, false)) {
        this.wordmarkHoldHintPulsed = true;
        this.pulseWordmarkHaptic();
      }
      if (shouldTriggerWordmarkCredits(elapsed, false)) {
        this.cancelWordmarkHold();
        this.pulseWordmarkHaptic();
        this.clearCreditsTransitionTimer();
        this.creditsTransition = true;
        this.getUIContext().getRouter().pushUrl({ url: 'pages/Credits' }).catch(() => {
          this.creditsTransition = false;
        });
      }
    }, 40);
  }

  private handleWordmarkTouch(event: TouchEvent): void {
    const touch = event.touches && event.touches.length > 0 ? event.touches[0] : undefined;
    if (event.type === TouchType.Down && touch) {
      this.startWordmarkHold(touch.windowX, touch.windowY);
    } else if (event.type === TouchType.Move && touch && this.wordmarkHoldStartMs > 0) {
      if (isWordmarkTouchCancelled(touch.windowX - this.wordmarkHoldOriginX, touch.windowY - this.wordmarkHoldOriginY)) {
        this.cancelWordmarkHold();
      }
    } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
      this.cancelWordmarkHold();
    }
  }

  @State private cardWidth: number = 108;
  private lastColorPaper: string = DEFAULT_PAPER;
  @State private filmOrder: string[] = [];
  @State private paperOrder: string[] = [];
  @State private showMaterialOrderHint: boolean = false;
  private materialOrderHintSeen: boolean = false;
  private materialSettings?: preferences.Preferences;

  private loadMaterialOrder(context: common.UIAbilityContext): void {
    const filmDefaults = ['kodak_gold_200', 'kodak_portra_400', 'cinestill_800t']
      .concat(this.films.map((stock: Stock) => stock.id));
    this.borders = availableFrameBorders(context.resourceManager);
    const borderDefaults = this.borders.map((border: FrameBorder) => border.id);
    this.borderOrder = borderDefaults.slice();
    const paperDefaults = [DEFAULT_PAPER].concat(this.papers.map((stock: Stock) => stock.id));
    this.filmOrder = materialOrder(filmDefaults, []);
    this.paperOrder = materialOrder(paperDefaults, []);
    try {
      const settings = preferences.getPreferencesSync(context, {name: 'settings'});
      this.materialSettings = settings;
      this.materialOrderHintSeen = settings.getSync('materialOrderHintSeen', false) === true;
      this.borderOrderHintSeen = settings.getSync('borderOrderHintSeen', false) === true;
      this.borderOrder = materialOrder(borderDefaults, settings.getSync('borderOrder', []) as string[]);
      this.filmOrder = materialOrder(filmDefaults, settings.getSync('filmOrder', []) as string[]);
      this.paperOrder = materialOrder(paperDefaults, settings.getSync('paperOrder', []) as string[]);
    } catch (err) { AppLog.failure('material order settings', err as BusinessError); }
  }

  private async saveMaterialPreference(key: string, value: string[] | boolean): Promise<void> {
    try {
      if (!this.materialSettings) return;
      this.materialSettings.putSync(key, value);
      await this.materialSettings.flush();
    } catch (err) { AppLog.failure('material order save', err as BusinessError); }
  }

  private updateMaterialOrderHint(): void {
    const expanded = this.hasStagePhoto() && (this.panel === 2 || this.wide());
    if (!expanded || this.tab !== BORDER_TAB) {
      this.showBorderOrderHint = false;
    } else if (!this.borderOrderHintSeen) {
      this.borderOrderHintSeen = true;
      this.showBorderOrderHint = true;
      this.saveMaterialPreference('borderOrderHintSeen', true);
    }
    if (!expanded || this.tab > 1) {
      this.showMaterialOrderHint = false;
    } else if (!this.materialOrderHintSeen) {
      this.materialOrderHintSeen = true;
      this.showMaterialOrderHint = true;
      this.saveMaterialPreference('materialOrderHintSeen', true);
    }
  }

  private orderedStocks(): Stock[] {
    const paper = this.tab === 1;
    const all = paper ? this.papers : this.films;
    const film = this.filmProfile(this.film);
    const ordered: Stock[] = [];
    for (const id of paper ? this.paperOrder : this.filmOrder) {
      const stock = all.find((item: Stock) => item.id === id);
      if (stock && (!paper || stock.monochrome === film.monochrome)) ordered.push(stock);
    }
    return ordered;
  }

  private moveStock(from: number, to: number): void {
    const paper = this.tab === 1;
    const current = paper ? this.paperOrder : this.filmOrder;
    const next = moveVisibleMaterial(current, this.orderedStocks().map((stock: Stock) => stock.id), from, to);
    if (next === current) return;
    if (paper) this.paperOrder = next;
    else this.filmOrder = next;
    this.saveMaterialPreference(paper ? 'paperOrder' : 'filmOrder', next);
  }
  private resetZoom(): void { this.zoom = 1; this.dx = 0; this.dy = 0; }
  private zoomTo(value: number): void {
    this.zoom = Math.max(1, Math.min(5, value));
    this.move(this.dx, this.dy);
  }
  private displayedWidth(): number {
    return this.displayedPhoto()?.getImageInfoSync().size.width ?? 1;
  }
  private displayedHeight(): number {
    return this.displayedPhoto()?.getImageInfoSync().size.height ?? 1;
  }
  private fittedScale(): number {
    if (!this.widthPx || !this.heightPx) return 0;
    const gutter = this.framed && !this.compare ? 16 : 0;
    return Math.min(Math.max(0, this.extentX - gutter) / this.displayedWidth(),
      Math.max(0, this.extentY - gutter) / this.displayedHeight());
  }
  private move(x: number, y: number): void {
    const scale = this.fittedScale();
    const maxX = Math.max(0, (this.displayedWidth() * scale * this.zoom - this.extentX) / 2);
    const maxY = Math.max(0, (this.displayedHeight() * scale * this.zoom - this.extentY) / 2);
    this.dx = Math.max(-maxX, Math.min(maxX, x)); this.dy = Math.max(-maxY, Math.min(maxY, y));
  }
  private changeTab(index: number): void {
    this.hideFan();
    this.tab = index;
    this.updateMaterialOrderHint();
    if (this.hasStagePhoto() && (index === BORDER_TAB || index === ADJUST_TAB)) {
      const needPreview = this.hasMaterials() && !this.preview;
      const needTone = index === BORDER_TAB && hasToneAdjustments(this.tone) && !this.tonedFull;
      if (!this.original || this.stageOriginalFromDisk || needPreview || needTone) {
        void this.ensureActiveStageHydrated({
          needInput: needPreview,
          needOriginal: true,
          needPreview: needPreview,
          needTone: needTone
        }, true);
      }
    }
  }
  private leaveDialog: CustomDialogController = new CustomDialogController({
    builder: LeaveEditorDialog({
      getTitle: () => this.isBatch() ? '退出这组照片？' : '放弃本次调整？',
      getDetail: () => {
        const unsaved = countUnsavedPhotos(this.batchItems);
        if (!this.isBatch()) return '未保存的调整将丢失，原照片会保留。';
        return unsaved > 0 ? '还有 ' + unsaved + ' 张照片的调整未保存，原照片会保留。' : '确定退出这组照片的编辑？原照片会保留。';
      },
      discard: () => this.closePhoto()
    }),
    customStyle: true, alignment: DialogAlignment.Center, autoCancel: true
  });
  private replaceDialog: CustomDialogController = new CustomDialogController({
    builder: LeaveEditorDialog({
      getTitle: () => this.isBatch() ? '替换这组照片？' : '替换当前照片？',
      getDetail: () => {
        const unsaved = countUnsavedPhotos(this.batchItems);
        if (!this.isBatch()) return '新照片导入成功后，本次未保存的调整会丢失。';
        return unsaved > 0 ? '导入新照片后，当前 ' + unsaved + ' 张未保存的调整会丢失。' : '确定替换当前这组照片？原照片会保留。';
      },
      confirmLabel: '替换照片', discard: () => this.finishReplacement(true), keep: () => this.finishReplacement(false)
    }),
    customStyle: true, alignment: DialogAlignment.Center, autoCancel: true,
    cancel: () => this.finishReplacement(false)
  });
  private stopSaveDialog: CustomDialogController = new CustomDialogController({
    builder: LeaveEditorDialog({
      title: '取消本次保存？', detail: '当前调整会保留，可以稍后再保存。',
      confirmLabel: '取消保存', keepLabel: '继续保存',
      discard: () => this.finishSaveConfirmation(true), keep: () => this.finishSaveConfirmation(false)
    }),
    customStyle: true, alignment: DialogAlignment.Center, autoCancel: true,
    cancel: () => this.finishSaveConfirmation(false)
  });

  private finishSaveConfirmation(cancel: boolean): void {
    const attempt = this.exportAttempt;
    if (!attempt) return;
    attempt.resolveConfirmation(cancel);
    if (!cancel) return;
    nativeEngine.cancelOperation(attempt.nativeOperation);
    this.exportAttempt = undefined;
    this.busy = false;
    this.message = '';
    this.saveHelpOpen = false;
    this.resumeSaveAuthorization();
    AppLog.record('export cancelled');
  }

  private resumeSaveAuthorization(): void {
    const resume = this.resumeSaveGrant;
    this.resumeSaveGrant = undefined;
    this.waitingForSaveGrant = false;
    resume?.();
  }

  private async publishExport(ctx: common.UIAbilityContext, attempt: ExportAttempt, temp: string,
    extension: string, title: string): Promise<string | undefined> {
    const library = photoAccessHelper.getPhotoAccessHelper(ctx);
    while (await attempt.beginCommit()) {
      const started = Date.now();
      try {
        const request = photoAccessHelper.MediaAssetChangeRequest.createAssetRequest(
          ctx, photoAccessHelper.PhotoType.IMAGE, extension, {title: title});
        request.addResource(photoAccessHelper.ResourceType.IMAGE_RESOURCE, fileUri.getUriFromPath(temp));
        await library.applyChanges(request);
        AppLog.record('export write ms=' + (Date.now() - started));
        return request.getAsset().displayName;
      } catch (err) {
        const bizErr = err as BusinessError;
        const msg = String(bizErr.message ?? err);
        if (!isGalleryPermissionError(bizErr.code, msg)) {
          throw new Error((bizErr.code !== undefined ? 'code=' + bizErr.code + ' ' : '') + msg);
        }
        AppLog.record('export grant expired' + (bizErr.code !== undefined ? ' code=' + bizErr.code : '') +
          (msg ? ' ' + msg.slice(0, 120) : ''));
        attempt.committing = false;
        this.waitingForSaveGrant = true;
        this.message = '请再点一次保存，继续写入相册';
        await new Promise<void>((resolve) => { this.resumeSaveGrant = resolve; });
        if (!attempt.cancelled) this.message = '正在保存';
      }
    }
    return undefined;
  }

  private closePhoto(): void {
    this.clearTransientMessageTimer();
    this.hideFan();
    this.cancelRawPredecode();
    this.cancelActiveHydration();
    this.stopImport();
    this.stopPreview(false);
    this.releaseNativeResources();
    this.clearAllPhotoCache();
    this.clearBorderOverlayCache();
    this.releaseStageMaps();
    this.clearAllThumbs();
    this.batchItems = [];
    this.activeIndex = 0;
    this.previousActiveIndex = -1;
    this.browseDirection = 0;
    this.recentPhotoId = '';
    this.filmstripVisibleRange = undefined;
    this.overviewVisibleRange = undefined;
    this.syncAll = true;
    this.overviewOpen = false;
    this.syncSheetOpen = false;
    this.exportModalOpen = false;
    this.resetBorder();
    this.resetGeometry();
    this.sourceUri = ''; this.sourceName = ''; this.widthPx = 0; this.heightPx = 0; this.linear = false;
    this.rawRotation = 0;
    this.film = ''; this.paper = ''; this.lastColorPaper = DEFAULT_PAPER;
    this.values = [0, 1, 1, 1];
    this.tone = DEFAULT_TONE_VALUES.slice();
    this.goodTone = DEFAULT_TONE_VALUES.slice();
    this.toneDragging = false;
    this.toneRendering = false;
    this.dirty = false; this.matched = false; this.message = '';
    this.tab = 0; this.panel = 1; this.panelPosition = 1; this.compare = false; this.resetZoom();
    this.updateMaterialOrderHint();
    this.bumpBatch();
    this.scheduleReviewPrompt();
  }

  private cancelReviewPrompt(): void {
    if (this.reviewTimer >= 0) clearTimeout(this.reviewTimer);
    this.reviewTimer = -1;
  }

  private scheduleReviewPrompt(): void {
    this.cancelReviewPrompt();
    this.reviewTimer = setTimeout(() => {
      this.reviewTimer = -1;
      if (!this.editorActive || !AppStorage.get<boolean>('appInForeground') || this.busy ||
        this.hasStagePhoto() || this.batchItems.length > 0 || this.importing || this.choosingPhoto ||
        AppStorage.get<boolean>('releaseNotesDialogOpen') === true) return;
      AppReviewService.requestIfEligible(this.getUIContext().getHostContext() as common.UIAbilityContext);
    }, 650);
  }

  onBackPress(): boolean {
    this.cancelReviewPrompt();
    if (this.exportModalOpen) {
      if (this.exportModalState === 'running' || this.exportModalState === 'ready' || this.exportModalState === 'waitingGrant') {
        this.cancelBatchExport();
      } else {
        this.closeBatchExportModal();
      }
      return true;
    }
    if (this.syncSheetOpen) { this.syncSheetOpen = false; return true; }
    if (this.overviewOpen) { this.setOverviewOpen(false); return true; }
    if (this.choosingPhoto) { this.cancelPhoto(); return true; }
    if (this.cropOpen) { this.cropOpen = false; return true; }
    if (this.framingOpen) { this.framingOpen = false; return true; }
    if (this.exportAttempt) {
      this.saveHelpOpen = false;
      if (this.exportAttempt.requestConfirmation()) this.stopSaveDialog.open();
      return true;
    }
    if (this.importing) { this.stopImport(); return true; }
    if (this.rendering) { this.stopPreview(true); return true; }
    if (this.borderLoading) {
      this.borderRequest++;
      this.borderLoading = false;
      return true;
    }
    if (this.busy) return false;
    if (!this.hasStagePhoto() && this.batchItems.length === 0) return false;
    if (!this.wide() && this.panel === 2) { this.snapPanel(1); return true; }
    if (countUnsavedPhotos(this.batchItems) > 0 || this.dirty || !this.matched) this.leaveDialog.open();
    else this.closePhoto();
    return true;
  }
  private async renderOriginal(params: string | undefined, geometry: PhotoGeometry,
    attempt: ExportAttempt, fastExport: boolean, tone: number[]): Promise<image.PixelMap | undefined> {
    const cacheDir = (this.getUIContext().getHostContext() as common.UIAbilityContext).cacheDir;
    const source = fs.openSync(this.sourceUri, fs.OpenMode.READ_ONLY);
    try {
      if (this.linear) {
        return await taskpool.execute(new taskpool.Task(renderRawPrint, this.assets, source.fd, params ?? '', cacheDir,
          this.rawRotation, geometry, attempt.nativeOperation, fastExport, tone.slice()), taskpool.Priority.HIGH) as image.PixelMap;
      }
      const frame = await this.readPhoto(source.fd, false, () => attempt.cancelled);
      if (attempt.cancelled) return undefined;
      if (params === undefined) {
        if (hasToneAdjustments(tone)) {
          const toneTask = new taskpool.Task(renderTonedMap, frame.pixels, frame.width, frame.height, 0, geometry, tone.slice());
          toneTask.setTransferList([frame.pixels]);
          return await taskpool.execute(toneTask, taskpool.Priority.HIGH) as image.PixelMap;
        }
        return geometryMap(frame.pixels, frame.width, frame.height, 0, geometry);
      }
      const task = new taskpool.Task(renderPixels, this.assets, frame.pixels,
        frame.width, frame.height, params, false, 0, geometry, attempt.nativeOperation, fastExport, tone.slice());
      task.setTransferList([frame.pixels]);
      return await taskpool.execute(task, taskpool.Priority.HIGH) as image.PixelMap;
    } finally { fs.closeSync(source); }
  }

  private rawSaveHint(): string {
    if (this.isBatch() || !this.hasStagePhoto() || !this.linear || this.hasMaterials()) return '';
    if (!this.film && !this.paper) return '保存 RAW 前请先选择胶片和相纸';
    return this.film ? '保存 RAW 前请先选择相纸' : '保存 RAW 前请先选择胶片';
  }

  private canSave(): boolean {
    return !!this.sourceUri && (this.hasMaterials() || (!this.linear && (this.hasGeometry() || !!this.borderId || hasToneAdjustments(this.tone)))) &&
      this.matched && !this.busy && !this.rendering && !this.borderLoading && !this.toneRendering;
  }

  private async save(): Promise<void> {
    if (!this.canSave()) return;
    this.cancelBatchPreload();
    this.evictAllInactivePhotoCache();
    if (this.predecodeTimer !== -1) {
      clearTimeout(this.predecodeTimer);
      this.predecodeTimer = -1;
    }
    const attempt = new ExportAttempt();
    this.exportAttempt = attempt;
    this.busy = true;
    this.message = '正在保存';
    const started = Date.now();
    const border = this.currentBorder();
    const framing = this.framingFor(border);
    const geometry = framing ? fullPhoto() : this.geometry;
    const title = exportTitle(this.sourceName, this.film, this.paper);
    const filmName = this.borderFilm(this.film);
    const quality = normalizeExportQuality(this.exportQuality);
    const fastExport = isFastExport(quality);
    const params = this.hasMaterials() ? this.params(this.film, this.paper, this.linear) : undefined;
    const toneSnapshot = this.tone.slice();
    AppLog.record('export start quality=' + quality);
    let print: image.PixelMap | undefined;
    let framed: image.PixelMap | undefined;
    let overlay: image.PixelMap | undefined;
    let temp: string = '';
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const encoder = image.createImagePacker();
      let mime: string;
      try { mime = exportMime(this.exportFormat, encoder.supportedFormats); }
      finally { await encoder.release(); }
      if (attempt.cancelled) return;
      const extension = exportExtension(mime);
      const renderStarted = Date.now();
      attempt.nativeOperation = nativeEngine.beginOperation();
      print = await this.renderOriginal(params, geometry, attempt, fastExport, toneSnapshot);
      if (!print || attempt.cancelled) return;
      AppLog.record('export render ms=' + (Date.now() - renderStarted));
      AppLog.record('export border ' + (border.id || 'none'));
      if (border.id) {
        overlay = await loadBorderOverlay(ctx.resourceManager, border);
        if (attempt.cancelled) return;
        framed = await taskpool.execute(new taskpool.Task(frameExport, print, border, overlay,
          filmName, framing), taskpool.Priority.HIGH) as image.PixelMap;
        if (attempt.cancelled) return;
      }
      const output = framed ?? print;
      const expected = output.getImageInfoSync().size;
      temp = ctx.cacheDir + '/print-' + util.generateRandomUUID() + '.' + extension;
      const file = fs.openSync(temp, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
      try {
        const encodeStarted = Date.now();
        const packer = image.createImagePacker();
        try { await packer.packToFile(output, file.fd, {format: mime, quality: 95}); }
        finally { await packer.release(); }
        if (attempt.cancelled) return;
        AppLog.record('export encode ms=' + (Date.now() - encodeStarted));
        const bytes = fs.statSync(file.fd).size;
        if (!bytes) throw new Error('图片编码结果为空');
        const encoded = image.createImageSource(temp);
        try {
          const info = await encoded.getImageInfo();
          const sameFormat = info.mimeType === mime ||
            (['image/heic', 'image/heif'].includes(mime) && ['image/heic', 'image/heif'].includes(info.mimeType));
          if (!sameFormat || info.size.width !== expected.width || info.size.height !== expected.height) {
            throw new Error('编码后的图片格式或尺寸不一致');
          }
          AppLog.record('export verified ' + info.mimeType + ' ' + info.size.width + 'x' + info.size.height);
        } finally { await encoded.release(); }
      } finally { fs.closeSync(file); }

      const savedName = await this.publishExport(ctx, attempt, temp, extension, title);
      if (savedName === undefined) return;
      this.dirty = false; this.message = '已保存到相册';
      const active = this.activeItem();
      if (active && active.uri === this.sourceUri) {
        active.dirty = false;
        active.exported = true;
        this.bumpBatch();
      }
      AppReviewService.recordExport(ctx);
      AppLog.record('export complete ' + mime + ' ' + expected.width + 'x' + expected.height);
      AppLog.record('export filename ' + savedName);
      AppLog.record('export total ms=' + (Date.now() - started));
    } catch (err) {
      if (!attempt.cancelled && this.exportAttempt === attempt) {
        this.message = '保存失败，请重试';
        AppLog.failure('export', err as BusinessError); console.error('SpektraLab export: ' + String(err));
      }
    } finally {
      nativeEngine.endOperation(attempt.nativeOperation);
      if (this.exportAttempt === attempt) {
        attempt.resolveConfirmation(false);
        this.exportAttempt = undefined;
        this.stopSaveDialog.close();
        this.busy = false;
        this.saveHelpOpen = false;
      }
      if (temp) {
        try { fs.unlinkSync(temp); } catch (err) { AppLog.failure('export cleanup', err as BusinessError); }
      }
      framed?.release(); print?.release(); overlay?.release();
      if (!this.editorActive) this.releaseNativeResources();
      else if (this.isBatch()) this.scheduleBatchPreload(260);
    }
  }

  private async selectExportQualityInline(quality: ExportQuality): Promise<void> {
    if (this.exportModalState !== 'confirm' && this.exportModalState !== 'ready') return;
    const normalized = normalizeExportQuality(quality);
    if (this.exportQuality === normalized) return;
    this.exportQuality = normalized;
    if (this.exportModalState === 'ready') {
      this.restageQuality = true;
      this.cancelBatchExport();
    }
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const settings = this.materialSettings ?? preferences.getPreferencesSync(ctx, {name: 'settings'});
      this.materialSettings = settings;
      settings.putSync('exportQuality', normalized);
      await settings.flush();
    } catch (err) {
      AppLog.failure('export quality save', err as BusinessError);
    }
  }

  private openExportConfirm(indices: number[]): void {
    if (!this.isBatch() || this.exportModalState === 'running' || this.exportModalState === 'ready' || this.exportModalState === 'waitingGrant') return;
    if (this.busy && !this.importing) return;
    this.stopImport();
    this.stopPreview(true);
    this.cancelRawPredecode();
    this.cancelBatchPreload();
    this.borderRequest++;
    this.borderLoading = false;
    const summary = summarizeBatchExport(this.batchItems, indices);
    this.completedAlbumKeys.clear();
    this.exportSummary = summary;
    this.exportModalState = 'confirm';
    this.exportModalError = '';
    this.exportModalOpen = true;
    if (summary.exportableIndices.length > 0) void this.runBatchExport();
  }

  private closeBatchExportModal(): void {
    if (this.exportModalState === 'ready') {
      this.closeAfterStaging = true;
      this.cancelBatchExport();
      return;
    }
    if (this.exportModalState !== 'confirm' && this.exportModalState !== 'done') return;
    if (this.completedAlbumKeys.size > 0) {
      try {
        const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
        new BatchAlbumTargets(ctx).finish(Array.from(this.completedAlbumKeys.values()));
        this.completedAlbumKeys.clear();
      } catch (err) { AppLog.failure('batch album dismiss', err as BusinessError); }
    }
    this.exportModalOpen = false;
    if (this.editorActive && this.isBatch()) this.scheduleBatchPreload(260);
  }

  private cancelBatchExport(): void {
    this.batchExportCancelled = true;
    this.exportCancelledRemaining = true;
    if (this.batchExportAttempt) {
      this.batchExportAttempt.cancelled = true;
      nativeEngine.cancelOperation(this.batchExportAttempt.nativeOperation);
    }
    this.resumeSaveAuthorization();
  }

  private resumeBatchGrant(): void {
    this.exportModalState = 'running';
    this.resumeSaveAuthorization();
  }

  private async reserveBatchTarget(targets: BatchAlbumTargets, index: number, item: BatchPhotoState,
    extension: string, library: photoAccessHelper.PhotoAccessHelper, quality: ExportQuality): Promise<void> {
    const title = exportTitle(item.name, item.film, item.paper);
    const border = this.borders.find((b: FrameBorder) => b.id === item.borderId) ?? NO_FRAME;
    const framing = item.borderFramings.get(this.framingKey(border, item.geometry.angle));
    const identity = fs.openSync(item.uri, fs.OpenMode.READ_ONLY);
    let sourceVersion: string;
    try {
      const info = fs.statSync(identity.fd);
      sourceVersion = info.size + '/' + info.mtime;
    } finally { fs.closeSync(identity); }
    const recipe = JSON.stringify([sourceVersion, quality, item.film, item.paper, item.values,
      item.tone, item.geometry, item.borderId, framing]);
    while (!this.batchExportCancelled && this.editorActive) {
      try {
        await targets.reserve(index, item.uri, title, extension, library, recipe);
        return;
      } catch (err) {
        const error = err as BusinessError;
        if (!isGalleryPermissionError(error.code, String(error.message ?? err))) throw err as Error;
        if (this.batchExportCancelled || !this.editorActive) return;
        this.exportModalState = 'waitingGrant';
        this.waitingForSaveGrant = true;
        await new Promise<void>((resolve) => { this.resumeSaveGrant = resolve; });
      }
    }
  }

  private async renderOriginalForItem(item: BatchPhotoState, attempt: ExportAttempt,
    fastExport: boolean): Promise<image.PixelMap | undefined> {
    const cacheDir = (this.getUIContext().getHostContext() as common.UIAbilityContext).cacheDir;
    const source = fs.openSync(item.uri, fs.OpenMode.READ_ONLY);
    try {
      if (item.linear) {
        if (item.widthPx === 0 || item.heightPx === 0) {
          const previewFrame = await taskpool.execute(
            new taskpool.Task(decodeRaw, source.fd, cacheDir, attempt.nativeOperation),
            taskpool.Priority.HIGH
          ) as RawFrame;
          if (attempt.cancelled) return undefined;
          let rotation = 0;
          if (previewFrame.displayPixels) {
            rotation = await rawPreviewRotation(source.fd, previewFrame.displayPixels,
              previewFrame.width, previewFrame.height);
          }
          item.widthPx = previewFrame.width;
          item.heightPx = previewFrame.height;
          item.rawRotation = rotation;
          if (item.pendingCropRatio.length > 0) {
            const totalRotation = (rotation + item.geometry.angle) % 360;
            const sideways = totalRotation % 180 !== 0;
            const aspect = sideways ? previewFrame.height / previewFrame.width : previewFrame.width / previewFrame.height;
            const baseGeom: PhotoGeometry = {
              angle: item.geometry.angle, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1
            };
            item.geometry = selectRatio(baseGeom, item.pendingCropRatio, aspect);
            item.pendingCropRatio = '';
          }
        }
        const border = this.borders.find((b: FrameBorder) => b.id === item.borderId) ?? NO_FRAME;
        const framing = item.borderFramings.get(this.framingKey(border, item.geometry.angle));
        const geometry = framing ? fullPhoto() : item.geometry;
        const params = hasBatchMaterials(item) ? this.paramsFor(item.film, item.paper, true, item.values) : '';
        return await taskpool.execute(
          new taskpool.Task(renderRawPrint, this.assets, source.fd, params, cacheDir,
            item.rawRotation, geometry, attempt.nativeOperation, fastExport, item.tone.slice()),
          taskpool.Priority.HIGH
        ) as image.PixelMap;
      }

      if (/\.jpe?g$/i.test(item.name) && !hasBatchMaterials(item) && !hasBatchTone(item) &&
        item.pendingCropRatio.length === 0 && !hasCrop(item.geometry) && item.geometry.angle === 0) {
        const frame = await this.readPhotoPixelMapOnly(source.fd, () => attempt.cancelled, false);
        item.widthPx = frame.width;
        item.heightPx = frame.height;
        item.rawRotation = 0;
        return frame.pixelMap;
      }
      const frame = await this.readPhoto(source.fd, false, () => attempt.cancelled);
      if (attempt.cancelled) return undefined;
      item.widthPx = frame.width;
      item.heightPx = frame.height;
      item.rawRotation = 0;
      if (item.pendingCropRatio.length > 0) {
        const sideways = item.geometry.angle % 180 !== 0;
        const aspect = sideways ? frame.height / frame.width : frame.width / frame.height;
        const baseGeom: PhotoGeometry = {
          angle: item.geometry.angle, ratio: 'free', left: 0, top: 0, right: 1, bottom: 1
        };
        item.geometry = selectRatio(baseGeom, item.pendingCropRatio, aspect);
        item.pendingCropRatio = '';
      }
      const border = this.borders.find((b: FrameBorder) => b.id === item.borderId) ?? NO_FRAME;
      const framing = item.borderFramings.get(this.framingKey(border, item.geometry.angle));
      const geometry = framing ? fullPhoto() : item.geometry;
      if (!hasBatchMaterials(item)) {
        if (hasBatchTone(item)) {
          const toneTask = new taskpool.Task(renderTonedMap, frame.pixels, frame.width, frame.height, 0, geometry, item.tone.slice());
          toneTask.setTransferList([frame.pixels]);
          return await taskpool.execute(toneTask, taskpool.Priority.HIGH) as image.PixelMap;
        }
        return geometryMap(frame.pixels, frame.width, frame.height, 0, geometry);
      }
      const params = this.paramsFor(item.film, item.paper, false, item.values);
      const task = new taskpool.Task(renderPixels, this.assets, frame.pixels,
        frame.width, frame.height, params, false, 0, geometry, attempt.nativeOperation, fastExport, item.tone.slice());
      task.setTransferList([frame.pixels]);
      return await taskpool.execute(task, taskpool.Priority.HIGH) as image.PixelMap;
    } finally { fs.closeSync(source); }
  }

  private async runBatchExport(): Promise<void> {
    const indices = this.exportSummary.exportableIndices.filter((idx: number) => !this.completedAlbumKeys.has(idx));
    if (indices.length === 0 || this.busy) return;
    if (this.predecodeTimer !== -1) {
      clearTimeout(this.predecodeTimer);
      this.predecodeTimer = -1;
    }
    this.cancelBatchPreload();
    this.evictAllInactivePhotoCache();
    this.busy = true;
    this.batchExportCancelled = false;
    this.exportCancelledRemaining = false;
    this.exportModalState = 'running';
    this.exportTotalSteps = this.exportSummary.exportableIndices.length;
    const previouslySaved = this.completedAlbumKeys.size;
    this.exportCurrentStep = previouslySaved + 1;
    this.exportSavedCount = previouslySaved;
    this.exportFailedIndices = [];
    this.exportFailedCount = 0;
    this.exportFailedNamesText = '';
    this.exportModalError = '';

    let mime: string = 'image/jpeg';
    let extension: string = 'jpg';
    try {
      const encoder = image.createImagePacker();
      try { mime = exportMime(this.exportFormat, encoder.supportedFormats); }
      finally { await encoder.release(); }
      extension = exportExtension(mime);
    } catch (err) {
      this.busy = false;
      this.exportModalState = 'confirm';
      this.exportModalError = (err as BusinessError).message ?? '无法初始化图片编码器';
      return;
    }

    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const quality = normalizeExportQuality(this.exportQuality);
    const fastExport = isFastExport(quality);
    AppLog.record('batch export start count=' + indices.length + ' quality=' + quality);

    let targets: BatchAlbumTargets;
    try {
      targets = new BatchAlbumTargets(ctx);
    } catch (err) {
      this.exportModalError = '无法读取相册写入记录，请重试';
      this.exportModalState = 'confirm';
      this.busy = false;
      AppLog.failure('batch album journal', err as BusinessError);
      return;
    }
    const staged = new Map<number, string>();
    try {
      const library = photoAccessHelper.getPhotoAccessHelper(ctx);
      for (let step = 0; step < indices.length; step++) {
        if (this.batchExportCancelled || !this.editorActive) break;
        const idx = indices[step];
        const item = this.batchItems[idx];
        if (!item || this.exportFailedIndices.includes(idx) || !canExportBatchItem(item)) continue;

        this.exportCurrentStep = previouslySaved + step + 1;
        this.exportCurrentId = item.id;
        this.exportCurrentName = item.name;
        this.exportCurrentStockLabel = item.film ? this.shortName(this.filmProfile(item.film)) : '原图调整';
        this.exportCurrentStage = '正在冲印';

        const attempt = new ExportAttempt();
        this.batchExportAttempt = attempt;
        let print: image.PixelMap | undefined;
        let framed: image.PixelMap | undefined;
        let overlay: image.PixelMap | undefined;
        let temp: string = '';

        try {
          attempt.nativeOperation = nativeEngine.beginOperation();
          print = await this.renderOriginalForItem(item, attempt, fastExport);
          if (!print || attempt.cancelled || this.batchExportCancelled) {
            if (this.batchExportCancelled) break;
            throw new Error('冲印未返回结果');
          }

          const border = this.borders.find((b: FrameBorder) => b.id === item.borderId) ?? NO_FRAME;
          const framing = item.borderFramings.get(this.framingKey(border, item.geometry.angle));
          if (border.id) {
            this.exportCurrentStage = '添加胶片边框';
            overlay = await loadBorderOverlay(ctx.resourceManager, border);
            if (attempt.cancelled || this.batchExportCancelled) {
              if (this.batchExportCancelled) break;
              throw new Error('边框加载取消');
            }
            framed = await taskpool.execute(
              new taskpool.Task(frameExport, print, border, overlay, this.borderFilm(item.film), framing),
              taskpool.Priority.HIGH
            ) as image.PixelMap;
            if (attempt.cancelled || this.batchExportCancelled) {
              if (this.batchExportCancelled) break;
              throw new Error('边框合成取消');
            }
          }

          this.exportCurrentStage = '编码照片';
          const output = framed ?? print;
          const expected = output.getImageInfoSync().size;
          temp = ctx.cacheDir + '/batch-stage-' + util.generateRandomUUID() + '.' + extension;
          const file = fs.openSync(temp, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE);
          try {
            const packer = image.createImagePacker();
            try { await packer.packToFile(output, file.fd, {format: mime, quality: 95}); }
            finally { await packer.release(); }
            if (attempt.cancelled || this.batchExportCancelled) break;
            if (!fs.statSync(file.fd).size) throw new Error('图片编码结果为空');
            const encoded = image.createImageSource(temp);
            try {
              const info = await encoded.getImageInfo();
              const sameFormat = info.mimeType === mime ||
                (['image/heic', 'image/heif'].includes(mime) && ['image/heic', 'image/heif'].includes(info.mimeType));
              if (!sameFormat || info.size.width !== expected.width || info.size.height !== expected.height) {
                throw new Error('编码后的图片格式或尺寸不一致');
              }
            } finally { await encoded.release(); }
          } finally { fs.closeSync(file); }

          staged.set(idx, temp);
          temp = '';
        } catch (err) {
          if (attempt.cancelled || this.batchExportCancelled) break;
          this.exportFailedIndices.push(idx);
          this.exportFailedCount = this.exportFailedIndices.length;
          AppLog.failure('batch export item ' + item.name, err as BusinessError);
        } finally {
          nativeEngine.endOperation(attempt.nativeOperation);
          if (this.batchExportAttempt === attempt) this.batchExportAttempt = undefined;
          if (temp) {
            try { fs.unlinkSync(temp); } catch (_) {}
          }
          await framed?.release();
          await print?.release();
          await overlay?.release();
        }
      }
      if (staged.size > 0 && !this.batchExportCancelled && this.editorActive) {
        this.exportModalState = 'ready';
        await new Promise<void>((resolve) => { this.resumeSaveGrant = resolve; });
      }
      for (const idx of indices) {
        const temp = staged.get(idx);
        if (!temp) continue;
        if (this.batchExportCancelled || !this.editorActive) break;
        const item = this.batchItems[idx];
        this.exportCurrentName = item.name;
        this.exportCurrentId = item.id;
        this.exportCurrentStep = this.exportSavedCount + 1;
        this.exportCurrentStage = '写入相册';
        try {
          await this.reserveBatchTarget(targets, idx, item, extension, library, quality);
          // A successful reservation must be filled even when Stop arrives during createAsset.
          // If authorization was cancelled before reservation there is no destination.
          if (!targets.has(idx)) break;
          const started = Date.now();
          const saved = await targets.write(idx, temp);
          AppLog.record('batch export write ms=' + (Date.now() - started));

          item.dirty = false;
          item.exported = true;
          if (idx === this.activeIndex) this.dirty = false;
          this.completedAlbumKeys.set(idx, saved.key);
          this.exportSavedCount = this.completedAlbumKeys.size;
          this.bumpBatch();
          AppReviewService.recordExport(ctx);
          AppLog.record('batch export item ok idx=' + idx + ' file=' + saved.name);
        } catch (err) {
          this.exportFailedIndices.push(idx);
          AppLog.failure('batch album write ' + item.name, err as BusinessError);
        }
      }
    } catch (err) {
      this.exportFailedIndices = indices.filter((idx: number) => !this.completedAlbumKeys.has(idx));
      AppLog.failure('batch album export', err as BusinessError);
    } finally {
      targets.closeAll();
      const retained = targets.retainedStages();
      staged.forEach((path: string) => {
        if (retained.includes(path)) return;
        try { fs.unlinkSync(path); } catch (_) {}
      });
    }

    if (this.completedAlbumKeys.size === this.exportTotalSteps) {
      try { targets.finish(Array.from(this.completedAlbumKeys.values())); }
      catch (err) { AppLog.failure('batch album journal finish', err as BusinessError); }
    }
    this.exportFailedCount = this.exportFailedIndices.length;
    this.exportFailedNamesText = this.exportFailedIndices
      .map((idx: number) => this.batchItems[idx]?.name ?? '')
      .filter((name: string) => name.length > 0)
      .join('、');
    this.busy = false;
    this.exportCurrentStage = '';
    this.exportModalState = 'done';
    if (this.closeAfterStaging) {
      this.closeAfterStaging = false;
      this.closeBatchExportModal();
    }
    if (this.restageQuality) {
      this.restageQuality = false;
      if (this.editorActive && this.exportModalOpen) void this.runBatchExport();
      return;
    }
    if (this.exportSavedCount > 0 && !this.exportCancelledRemaining && this.exportFailedCount === 0) {
      this.message = '已保存 ' + this.exportSavedCount + ' 张照片到相册';
    }
    if (!this.editorActive) this.releaseNativeResources();
  }

  @Builder
  action(label: string, fn: () => void, accent: boolean = false) {
    Button(label, {type: ButtonType.Normal}).borderRadius(CORNER_RADIUS).fontSize(16).height(48).fontColor(accent ? '#EFBD70' : '#ECEAE5')
      .backgroundColor('#303032').onClick(fn)
  }

  @Builder
  photo() {
    Stack({alignContent: Alignment.BottomEnd}) {
      Stack() {
        Image(this.displayedPhoto())
          .width(this.displayedWidth() * this.fittedScale()).height(this.displayedHeight() * this.fittedScale())
          .objectFit(ImageFit.Contain).borderRadius(this.framed && !this.compare ? 0 : CORNER_RADIUS).clip(true)
          .colorFilter(this.activeColorFilter())
          .scale({x: this.zoom, y: this.zoom}).translate({x: this.dx, y: this.dy})
      }.width('100%').height('100%').borderRadius(CORNER_RADIUS).clip(true)
        .onAreaChange((_a, b) => { this.extentX = Number(b.width); this.extentY = Number(b.height); this.move(this.dx, this.dy); })
        .gesture(GestureGroup(GestureMode.Exclusive,
          PinchGesture().onActionStart(() => { this.pinchStart = this.zoom; })
            .onActionUpdate(e => { this.zoomTo(this.pinchStart * e.scale); }),
          PanGesture().onActionStart(() => { this.panX = this.dx; this.panY = this.dy; })
            .onActionUpdate(e => { this.move(this.panX + e.offsetX, this.panY + e.offsetY); }),
          LongPressGesture().onAction(() => {
            this.compare = true;
            if (!this.original || (this.hasGeometry() && !this.croppedOriginal)) {
              void this.ensureActiveStageHydrated({ needOriginal: true });
            }
          }).onActionEnd(() => { this.compare = false; })
            .onActionCancel(() => { this.compare = false; }),
          TapGesture({count: 2}).onAction(() => { this.zoomTo(this.zoom > 1 ? 1 : 2); })
        ))
      if ((this.message === '正在冲印' && !this.compare) || this.message === '正在保存') {
        Stack({alignContent: Alignment.Center}) {
          DevelopingFilm({label: this.message, onSaveHelp: () => { this.saveHelpOpen = true; }})
        }.width('100%').height('100%').hitTestBehavior(HitTestMode.Transparent)
      }
      if (this.isBatch()) {
        Text(String(this.activeIndex + 1).padStart(2, '0') + ' / ' + String(this.batchItems.length).padStart(2, '0') +
          (this.film ? ' · ' + this.shortName(this.filmProfile(this.film)) : ''))
          .fontSize(12).fontWeight(FontWeight.Medium).fontColor('#F2ECE5')
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor('#C8171819').borderRadius(8)
          .border({ width: 0.5, color: '#4DDFB26B', radius: 8 })
          .position({ x: 10, y: 10 }).hitTestBehavior(HitTestMode.None)
      }
      Row({space: 6}) {
        Button(this.canAdjustFraming() ? '调整取景' : '裁切', {type: ButtonType.Normal})
          .id('photo-crop-action').height(36).width(this.canAdjustFraming() ? 82 : 58).borderRadius(CORNER_RADIUS)
          .padding({left: 8, right: 8})
          .fontSize(13).fontColor(this.hasGeometry() || this.framingFor(this.currentBorder()) ? '#FFDA9E' : '#F2ECE5')
          .backgroundColor('#AD252425').accessibilityText(this.canAdjustFraming() ? '调整边框取景' : '裁切与旋转')
          .enabled(!this.busy)
          .onClick(() => {
            void this.openGeometryEditor(this.canAdjustFraming());
          })
        Button({type: ButtonType.Normal}) {
          Image($r('app.media.compare_icon')).width(16).height(16)
        }.width(36).height(36).borderRadius(CORNER_RADIUS).backgroundColor(this.compare ? '#B86A512F' : '#AD252425')
          .accessibilityText('按住查看原图，松开查看成片').onTouch(e => {
            if (e.type === TouchType.Down) {
              this.compare = true;
              if (!this.original || (this.hasGeometry() && !this.croppedOriginal)) {
                void this.ensureActiveStageHydrated({ needOriginal: true });
              }
            }
            if (e.type === TouchType.Up || e.type === TouchType.Cancel) this.compare = false;
          })
      }.margin(10)
    }.width('100%').layoutWeight(1).clip(true)
  }

  private hasMaterials(): boolean { return this.film.length > 0 && this.paper.length > 0; }

  private async clearMaterials(syncOthers: boolean = true): Promise<void> {
    const request = ++this.materialRequest;
    this.cancelBatchPreload();
    this.cancelActiveDerivedHydration();
    this.stopPreview(false);
    if ((!this.original || this.stageOriginalFromDisk) && this.hasStagePhoto()) {
      const targetId = this.stagePhotoId;
      const ok = await this.ensureActiveStageHydrated({ needOriginal: true });
      if (!ok || !this.editorActive || this.stagePhotoId !== targetId || request !== this.materialRequest) return;
    }
    this.film = ''; this.paper = ''; this.lastColorPaper = DEFAULT_PAPER;
    this.values = [0, 1, 1, 1];
    const preview = this.preview, cropped = this.croppedPreview;
    const oldToned = this.tonedFull, oldCroppedToned = this.croppedToned;
    this.preview = undefined; this.croppedPreview = undefined;
    this.tonedFull = undefined; this.croppedToned = undefined;
    this.stagePreviewKey = '';
    this.stageToneKey = '';
    this.goodTone = DEFAULT_TONE_VALUES.slice();
    preview?.release(); cropped?.release();
    oldToned?.release(); oldCroppedToned?.release();
    const base = this.croppedOriginal ?? this.original;
    if (base && this.original && this.borderId && !hasToneAdjustments(this.tone)) {
      this.replaceFrame(base, this.original, '');
    }
    this.goodFilm = ''; this.goodPaper = ''; this.goodValues = this.values.slice();
    this.borderSourceRevision++;
    this.retryFilm = ''; this.retryPaper = ''; this.retryValues = [];
    this.matched = true;
    this.dirty = this.hasGeometry() || !!this.borderId || hasToneAdjustments(this.tone);
    this.message = ''; this.compare = false;
    const active = this.activeItem();
    if (active && active.uri === this.sourceUri) {
      active.film = '';
      active.paper = '';
      active.lastColorPaper = DEFAULT_PAPER;
      active.values = DEFAULT_BATCH_VALUES.slice();
      active.dirty = this.dirty;
      active.exported = false;
    }
    if (syncOthers && this.isBatch() && this.syncAll && this.films.length > 0) {
      const clearStock = this.films[0];
      for (let i = 0; i < this.batchItems.length; i++) {
        if (i !== this.activeIndex &&
          applyStockPickToItem(this.batchItems[i], clearStock, this.films, this.papers, DEFAULT_FILM, DEFAULT_PAPER)) {
          this.invalidateLookThumb(this.batchItems[i].id);
          this.invalidateCachedDerived(this.batchItems[i].id, true, true);
        }
      }
    }
    this.bumpBatch();
    if (hasToneAdjustments(this.tone)) {
      void this.processTone(false);
    } else {
      this.updateActiveLookThumb();
      if (this.isBatch()) this.scheduleBatchPreload(260);
    }
  }

  private selected(stock: Stock): boolean { return stock.id === (stock.paper ? this.paper : this.film); }

  private shortName(stock: Stock): string {
    if (stock.id === 'fujifilm_crystal_archive_typeii') return 'Crystal Archive II';
    if (stock.id === 'ilford_multigrade_iv_rc') return 'Multigrade IV RC';
    return stock.name.replace('Kodak Professional ', '').replace('Kodak Portra ', 'Portra ')
      .replace('Fujifilm ', '').replace(' (Push ', ' +').replace(')', '');
  }

  private pick(stock: Stock): void {
    if (this.busy || !this.hasStagePhoto()) return;
    if (!stock.id) { void this.clearMaterials(true); return; }
    this.materialRequest++;
    if (this.selected(stock)) return;
    this.cancelBatchPreload();
    const active = this.activeItem();
    if (active && active.uri === this.sourceUri) {
      if (!applyStockPickToItem(active, stock, this.films, this.papers, DEFAULT_FILM, DEFAULT_PAPER)) return;
      this.film = active.film;
      this.paper = active.paper;
      this.lastColorPaper = active.lastColorPaper;
    } else if (stock.paper) {
      this.paper = stock.id;
      if (!this.film) this.film = DEFAULT_FILM;
    } else {
      const paper = this.papers.find((s: Stock) => s.id === this.paper)!;
      if (!this.paper) this.paper = stock.monochrome ? stock.targetPrint : DEFAULT_PAPER;
      if (!stock.reversal && stock.monochrome !== paper.monochrome) {
        this.paper = stock.monochrome ? stock.targetPrint : this.lastColorPaper;
      }
      if (paper.id && !paper.monochrome) this.lastColorPaper = paper.id;
      this.film = stock.id;
    }
    if (this.isBatch() && this.syncAll) {
      for (let i = 0; i < this.batchItems.length; i++) {
        if (i !== this.activeIndex &&
          applyStockPickToItem(this.batchItems[i], stock, this.films, this.papers, DEFAULT_FILM, DEFAULT_PAPER)) {
          this.invalidateLookThumb(this.batchItems[i].id);
          this.invalidateCachedDerived(this.batchItems[i].id, true, true);
        }
      }
    }
    this.bumpBatch();
    this.process();
  }

  @Builder
  cover(stock: Stock, fit: ImageFit = ImageFit.Cover) {
    if (stock.id) {
      Image($rawfile('materials/' + stock.id + '.webp')).objectFit(fit)
        .width('100%').height('100%').draggable(false).accessibilityLevel('no')
    } else {
      Text('—').fontSize(24).fontColor('#85827F').textAlign(TextAlign.Center)
        .width('100%').height('100%').backgroundColor('#302F30').accessibilityLevel('no')
    }
  }

  @Builder
  materialRow(stock: Stock, linked: boolean) {
    Row({space: 12}) {
      Stack() { this.cover(stock) }.width(68).height(44).borderRadius(CORNER_RADIUS).clip(true)
      Column({space: 2}) {
        Text(this.shortName(stock)).fontSize(15).fontWeight(FontWeight.Medium).fontColor('#F0EBE5')
        if (stock.id) {
        Text(stock.name.split(' ')[0] + ' · ' + (stock.paper ?
          (stock.id === 'kodak_2383' || stock.id === 'kodak_2393' ? '电影印片' : '相纸') : stock.group))
          .fontSize(12).fontColor('#B2AEA9')
        }
      }.alignItems(HorizontalAlign.Start).layoutWeight(1)
      if (linked) {
        Image($r('app.media.chevron')).width(16).height(16)
      } else if (this.selected(stock)) {
        Text('✓').fontSize(16).fontColor('#EDBD72')
      }
    }.padding({left: 8, right: 12, top: 6, bottom: 6}).width('100%')
      .backgroundColor('#292829').borderRadius(CORNER_RADIUS)
      .border({radius: CORNER_RADIUS, width: !linked && this.selected(stock) ? 1 : 0, color: '#DFB26B'})
      .accessibilityText(stock.name + (this.selected(stock) ? '，已选中' : ''))
      .onClick(() => { if (linked) this.changeTab(stock.paper ? 1 : 0); else this.pick(stock); })
  }

  @Builder
  card(stock: Stock) {
    Column() {
      Stack({alignContent: Alignment.TopEnd}) {
        this.cover(stock)
        if (this.selected(stock)) {
          Text('✓').fontSize(11).fontWeight(FontWeight.Bold).fontColor('#292016')
            .textAlign(TextAlign.Center).width(16).height(16).borderRadius(Math.min(CORNER_RADIUS, 8))
            .backgroundColor('#F1C077').margin(5)
        }
      }.width('100%').height(66).borderRadius(CORNER_RADIUS).clip(true)
      Text(this.shortName(stock)).width('100%').height(28).fontSize(12).minFontSize(10).maxFontSize(12)
        .maxLines(1).textOverflow({overflow: TextOverflow.Ellipsis}).textAlign(TextAlign.Center)
        .fontWeight(this.selected(stock) ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.selected(stock) ? '#F1C077' : '#DBD7D1')
    }.width(this.cardWidth).padding(1.5).clip(true).borderRadius(CORNER_RADIUS)
      .backgroundColor(this.selected(stock) ? '#2C2925' : '#252426')
      .border({radius: CORNER_RADIUS, width: 1.5, color: this.selected(stock) ? '#E6B162' : '#333132'})
      .accessibilityText(stock.name + (this.selected(stock) ? '，已选中' : ''))
      .onClick(() => this.pick(stock))
  }

  @Builder
  materials(full: boolean) {
    if (full && this.showMaterialOrderHint) {
      Text('长按拖动可调整顺序').fontSize(13).fontColor('#EFCD97').width('100%')
        .padding({left: 8, right: 8, bottom: 8})
    }
    List({space: 8, scroller: full ? undefined : this.materialStripScroller}) {
      ListItem() {
        if (full) {
          this.materialRow(this.tab === 1 ? this.papers[0] : this.films[0], false)
        } else {
          this.card(this.tab === 1 ? this.papers[0] : this.films[0])
        }
      }
      ForEach(this.orderedStocks(), (stock: Stock) => {
        ListItem() {
          if (full) { this.materialRow(stock, false) } else { this.card(stock) }
        }.id((full ? 'material-row-' : 'material-card-') + stock.id)
      }, (stock: Stock) => stock.id)
        .onMove((from: number, to: number) => this.moveStock(from, to))
    }.id(full ? 'material-library' : 'material-strip')
      .listDirection(full ? Axis.Vertical : Axis.Horizontal)
      .layoutWeight(full ? 1 : 0)
      .height(full ? '100%' : 102).width('100%').scrollBar(BarState.Off)
      .onAreaChange((_a, area) => { this.cardWidth = Math.max(84, (Number(area.width) - 16) / 3); })
  }

  @Builder
  compactMaterials() {
    Stack({alignContent: Alignment.TopStart}) {
      Column() {
        this.materials(false)
        if (this.filmProfile(this.film).reversal) {
          Text('反转片直扫').fontSize(15).fontColor('#E6E0D9')
            .width('100%').padding(12).margin({top: 8}).backgroundColor('#292829').borderRadius(CORNER_RADIUS)
        } else {
          Text(this.tab === 0 ? '相纸' : '胶片').width('100%').fontSize(12).fontColor('#C3BDB6')
            .margin({top: 8, bottom: 5})
          ForEach((this.tab === 0 ? this.papers : this.films).filter((s: Stock) => this.selected(s)), (stock: Stock) => {
            this.materialRow(stock, true)
          }, (s: Stock) => s.id)
        }
      }.width('100%').opacity(this.fanVisible ? 0 : 1)
        .hitTestBehavior(this.fanVisible ? HitTestMode.None : HitTestMode.Default)
        .accessibilityLevel(this.fanVisible ? 'no-hide-descendants' : 'auto')
      if (this.fanVisible) { this.materialFan() }
    }.width('100%').onAreaChange((_old: Area, area: Area) => { this.fanHeight = Number(area.height); })
    Column() { this.materialPager(48) }.width('100%').margin({top: 10})
  }

  @Builder
  adjustmentSlider(index: number) {
    Slider({value: this.values[index], min: index === 0 ? -this.limits[0] : 0,
      max: this.limits[index], step: 0.1, style: SliderStyle.InSet})
      .id('adjust-slider-film-' + index)
      .width('100%').height(44).trackThickness(24)
      .blockSize({width: 18, height: 18})
      .selectedColor('#DCAF70').trackColor('#393638').blockColor('#FFF2DC')
      .blockBorderColor('#E7CDA7').blockBorderWidth(1)
      .sliderInteractionMode(SliderInteraction.SLIDE_ONLY)
      .onGestureJudgeBegin((info: GestureInfo, event: BaseGestureEvent) => {
        if (info.isSystemGesture && info.type === GestureControl.GestureType.PAN_GESTURE) {
          const pan = event as PanGestureEvent;
          if (!horizontalAdjustment(pan.offsetX, pan.offsetY)) return GestureJudgeResult.REJECT;
        }
        return GestureJudgeResult.CONTINUE;
      })
      .accessibilityText(this.labels[index]).enabled(this.hasMaterials())
      .onChange((v, mode) => this.adjust(index, v, mode))
  }

  @Builder
  toneSlider(toneIndex: number) {
    Slider({value: this.tone[toneIndex], min: TONE_MIN, max: TONE_MAX, step: 1, style: SliderStyle.InSet})
      .id('adjust-slider-' + this.toneIds[toneIndex])
      .width('100%').height(44).trackThickness(24)
      .blockSize({width: 18, height: 18})
      .selectedColor('#DCAF70').trackColor('#393638').blockColor('#FFF2DC')
      .blockBorderColor('#E7CDA7').blockBorderWidth(1)
      .sliderInteractionMode(SliderInteraction.SLIDE_ONLY)
      .onGestureJudgeBegin((info: GestureInfo, event: BaseGestureEvent) => {
        if (info.isSystemGesture && info.type === GestureControl.GestureType.PAN_GESTURE) {
          const pan = event as PanGestureEvent;
          if (!horizontalAdjustment(pan.offsetX, pan.offsetY)) return GestureJudgeResult.REJECT;
        }
        return GestureJudgeResult.CONTINUE;
      })
      .accessibilityText(this.toneLabels[toneIndex]).enabled(this.hasStagePhoto())
      .onChange((v, mode) => this.adjustTone(toneIndex, v, mode))
  }

  private adjust(index: number, value: number, mode: SliderChangeMode): void {
    if (!this.hasMaterials()) return;
    this.cancelBatchPreload();
    this.values[index] = value;
    this.matched = false;
    const active = this.activeItem();
    if (active && active.uri === this.sourceUri) {
      applyAdjustmentToItem(active, index, value);
    }
    if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
      if (this.isBatch() && this.syncAll && shouldLiveSyncAdjustment(index)) {
        for (let i = 0; i < this.batchItems.length; i++) {
          if (i !== this.activeIndex && applyAdjustmentToItem(this.batchItems[i], index, value)) {
            this.invalidateLookThumb(this.batchItems[i].id);
            this.invalidateCachedDerived(this.batchItems[i].id, true, true);
          }
        }
      }
      this.bumpBatch();
      this.process();
    }
  }

  private resetFilmAdjustment(index: number): void {
    this.cancelBatchPreload();
    const resetVal = index === 0 ? 0 : 1;
    this.values[index] = resetVal;
    const active = this.activeItem();
    if (active && active.uri === this.sourceUri) applyAdjustmentToItem(active, index, resetVal);
    if (this.isBatch() && this.syncAll && shouldLiveSyncAdjustment(index)) {
      for (let i = 0; i < this.batchItems.length; i++) {
        if (i !== this.activeIndex && applyAdjustmentToItem(this.batchItems[i], index, resetVal)) {
          this.invalidateLookThumb(this.batchItems[i].id);
          this.invalidateCachedDerived(this.batchItems[i].id, true, true);
        }
      }
    }
    this.bumpBatch();
    this.process();
  }

  private adjustTone(toneIndex: number, value: number, mode: SliderChangeMode): void {
    if (!this.hasStagePhoto()) return;
    this.cancelBatchPreload();
    const needPreview = this.hasMaterials() && !this.preview;
    if (mode === SliderChangeMode.Begin && (!this.untonedFull() || this.stageOriginalFromDisk || needPreview)) {
      void this.ensureActiveStageHydrated({
        needInput: needPreview,
        needOriginal: true,
        needPreview: needPreview
      });
    }
    const next = normalizeToneValue(value);
    if (this.tone[toneIndex] !== next) {
      const updated = this.tone.slice();
      updated[toneIndex] = next;
      this.tone = updated;
    }
    const active = this.activeItem();
    if (active && active.uri === this.sourceUri) {
      applyToneToItem(active, toneIndex, next);
      this.dirty = active.dirty;
    } else {
      this.dirty = this.hasMaterials() || this.hasGeometry() || !!this.borderId || hasToneAdjustments(this.tone);
    }
    if (mode === SliderChangeMode.Begin || mode === SliderChangeMode.Moving) {
      this.toneDragging = true;
      if (this.framed) {
        void this.processTone(true, true);
      }
    } else if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
      this.toneDragging = false;
      if (this.isBatch() && this.syncAll) {
        for (let i = 0; i < this.batchItems.length; i++) {
          if (i !== this.activeIndex && applyToneToItem(this.batchItems[i], toneIndex, next)) {
            this.invalidateLookThumb(this.batchItems[i].id);
            this.invalidateCachedDerived(this.batchItems[i].id, false, true, false, true);
          }
        }
      }
      this.bumpBatch();
      void this.processTone(true, false);
    }
  }

  private resetTone(toneIndex: number): void {
    if (!this.hasStagePhoto()) return;
    this.cancelBatchPreload();
    this.toneDragging = false;
    const updated = this.tone.slice();
    updated[toneIndex] = 0;
    this.tone = updated;
    const active = this.activeItem();
    if (active && active.uri === this.sourceUri) {
      applyToneToItem(active, toneIndex, 0);
      this.dirty = active.dirty;
    } else {
      this.dirty = this.hasMaterials() || this.hasGeometry() || !!this.borderId || hasToneAdjustments(this.tone);
    }
    if (this.isBatch() && this.syncAll) {
      for (let i = 0; i < this.batchItems.length; i++) {
        if (i !== this.activeIndex && applyToneToItem(this.batchItems[i], toneIndex, 0)) {
          this.invalidateLookThumb(this.batchItems[i].id);
          this.invalidateCachedDerived(this.batchItems[i].id, false, true, false, true);
        }
      }
    }
    this.bumpBatch();
    void this.processTone(true, false);
  }

  @Builder
  filmAdjustmentRow(index: number) {
    Row({space: 8}) {
      Text(this.labels[index]).width(42).maxLines(1).textAlign(TextAlign.Start)
        .fontSize(14).fontWeight(FontWeight.Medium).fontColor('#E6E0D9')
      Column() { this.adjustmentSlider(index) }.layoutWeight(1)
      Text(this.values[index].toFixed(1) + (index === 0 ? ' EV' : ' ×'))
        .id('adjust-value-film-' + index)
        .width(54).textAlign(TextAlign.End).fontSize(13).fontColor('#EFBD70')
      Button({type: ButtonType.Normal}) {
        Image($r('app.media.reset_icon')).width(15).height(15)
      }.id('adjust-reset-film-' + index).height(32).width(32).backgroundColor('#302E2D').borderRadius(CORNER_RADIUS)
        .accessibilityText('复位' + this.labels[index]).onClick(() => this.resetFilmAdjustment(index))
    }.height(44).width('100%').margin({top: 4, bottom: 4}).enabled(this.hasMaterials())
      .opacity(this.hasMaterials() ? 1 : 0.45)
  }

  @Builder
  toneAdjustmentRow(toneIndex: number) {
    Row({space: 8}) {
      Text(this.toneLabels[toneIndex]).width(42).maxLines(1).textAlign(TextAlign.Start)
        .fontSize(14).fontWeight(FontWeight.Medium).fontColor('#E6E0D9')
      Column() { this.toneSlider(toneIndex) }.layoutWeight(1)
      Text(formatToneValue(this.tone[toneIndex]))
        .id('adjust-value-' + this.toneIds[toneIndex])
        .width(54).textAlign(TextAlign.End).fontSize(13).fontColor('#EFBD70')
      Button({type: ButtonType.Normal}) {
        Image($r('app.media.reset_icon')).width(15).height(15)
      }.id('adjust-reset-' + this.toneIds[toneIndex]).height(32).width(32).backgroundColor('#302E2D').borderRadius(CORNER_RADIUS)
        .accessibilityText('复位' + this.toneLabels[toneIndex]).onClick(() => this.resetTone(toneIndex))
    }.height(44).width('100%').margin({top: 4, bottom: 4}).enabled(this.hasStagePhoto())
      .opacity(this.hasStagePhoto() ? 1 : 0.45)
  }

  @Builder
  adjustments() {
    if (this.isBatch() && this.syncAll) {
      Text('整组模式下，曝光仍按单张调节；其余参数同步整组')
        .id('adjust-batch-sync-hint')
        .fontSize(11).fontColor('#BEB5AA').width('100%').padding({ left: 2, right: 2, bottom: 4 })
    }
    this.filmAdjustmentRow(0)
    this.toneAdjustmentRow(0)
    this.toneAdjustmentRow(1)
    this.toneAdjustmentRow(2)
    this.filmAdjustmentRow(1)
    this.filmAdjustmentRow(2)
    if (!this.filmProfile(this.film).reversal) {
      this.filmAdjustmentRow(3)
    }
  }

  @Builder
  borderCard(border: FrameBorder, grid: boolean) {
    FrameBorderCard({
      preset: border, getSource: () => this.framingFor(border) ? this.effectiveFull() : this.borderBase(),
      getFraming: () => this.framingFor(border), getFilm: () => this.borderFilm(this.goodFilm),
      sourceRevision: this.borderSourceRevision, selected: this.borderId === border.id,
      cardWidth: grid ? Math.max(60, (this.borderListWidth - 16) / 3) : this.borderStripWidth(),
      compact: !grid,
      onSelect: () => this.chooseBorder(border)
    })
  }

  private borderStripWidth(): number { return Math.max(64, (this.borderListWidth - 24) / 2.65); }

  private borderStripStart(): number {
    return Math.max(0, this.borderOrder.indexOf(this.borderId));
  }

  private moveBorder(from: number, to: number): void {
    const next = moveVisibleMaterial(this.borderOrder, this.borderOrder, from, to);
    if (next === this.borderOrder) return;
    this.borderOrder = next;
    this.saveMaterialPreference('borderOrder', next);
  }

  @Builder
  borderList(grid: boolean) {
    List({space: grid ? 8 : 12, initialIndex: grid ? 0 : this.borderStripStart(),
      scroller: grid ? undefined : this.borderStripScroller}) {
      ListItem() { this.borderCard(NO_FRAME, grid) }
      ForEach(this.borderOrder.map((id: string) => this.borders.find((border: FrameBorder) => border.id === id)!),
        (border: FrameBorder) => {
        ListItem() { this.borderCard(border, grid) }
      }, (border: FrameBorder) => border.id)
        .onMove((from: number, to: number) => this.moveBorder(from, to))
    }.id(grid ? 'border-grid' : 'border-strip')
      .listDirection(grid ? Axis.Vertical : Axis.Horizontal)
      .lanes(grid ? 3 : 1, grid ? 8 : 0)
      .width('100%').layoutWeight(grid ? 1 : 0)
      .height(grid ? '100%' : Math.min(Math.round(this.borderStripWidth()), this.compactHeight() - 150) + 43)
      .scrollBar(grid ? BarState.Auto : BarState.Off)
  }

  @Builder
  borderPicker(forceGrid: boolean) {
    Column({space: 8}) {
      if (forceGrid || this.panel === 2) {
        this.borderName()
        if (this.showBorderOrderHint) {
          Text('长按拖动可调整顺序').fontSize(13).fontColor('#EFCD97').width('100%')
            .padding({left: 8, right: 8, bottom: 4})
        }
        this.borderList(true)
      } else {
        Stack({alignContent: Alignment.TopStart}) {
          Column({space: 8}) {
            this.borderName()
            this.borderList(false)
          }.width('100%').opacity(this.fanVisible ? 0 : 1)
            .hitTestBehavior(this.fanVisible ? HitTestMode.None : HitTestMode.Default)
            .accessibilityLevel(this.fanVisible ? 'no-hide-descendants' : 'auto')
          if (this.fanVisible) { this.materialFan() }
        }.width('100%').onAreaChange((_old: Area, area: Area) => { this.fanHeight = Number(area.height); })
        this.materialPager(36)
      }
    }.width('100%').layoutWeight(1).alignItems(HorizontalAlign.Start)
      .onAreaChange((_old, area) => { this.borderListWidth = Number(area.width); })
  }

  @Builder
  borderName() {
    Text(this.currentBorder().name).id('border-current-name').fontSize(15).fontWeight(FontWeight.Bold)
      .fontColor('#F2ECE5').height(28).maxLines(1).textOverflow({overflow: TextOverflow.Ellipsis}).width('100%')
  }

  private pickerPages(): MaterialPage[] {
    if (this.tab === BORDER_TAB) {
      return [NO_FRAME].concat(this.borderOrder.map((id: string) =>
        this.borders.find((border: FrameBorder) => border.id === id)!)).map((border: FrameBorder): MaterialPage => {
        return {id: border.id, name: border.name, border: border};
      });
    }
    const stocks = this.orderedStocks();
    const pages = this.tab === 1 && stocks.length === 1 ? stocks :
      [this.tab === 1 ? this.papers[0] : this.films[0]].concat(stocks);
    return pages
      .map((stock: Stock): MaterialPage => {
        return {id: stock.id, name: this.shortName(stock), stock: stock};
      });
  }

  private pagerIndex(): number {
    const id = this.tab === BORDER_TAB ? this.borderId : this.tab === 1 ? this.paper : this.film;
    return Math.max(0, this.pickerPages().findIndex((option: MaterialPage) => option.id === id));
  }

  private pagerReady(): boolean {
    return !this.busy && this.panel === 1;
  }

  private previewPager(position: number): void {
    this.fanPosition = position;
    if (this.fanVisible) return;
    this.fanPages = this.pickerPages();
    this.getUIContext().animateTo({duration: 180, curve: Curve.EaseOut}, () => { this.fanVisible = true; });
  }

  private hideFan(): void {
    if (!this.fanVisible) return;
    this.getUIContext().animateTo({duration: 190, curve: Curve.EaseOut}, () => { this.fanVisible = false; });
  }

  private async commitPager(index: number): Promise<void> {
    const tab = this.tab;
    const option = (this.fanVisible ? this.fanPages : this.pickerPages())[index];
    if (this.fanVisible) this.fanPosition = index;
    this.hideFan();
    if (!option || !this.pagerReady()) return;
    if (option.border) {
      await this.chooseBorder(option.border);
      if (this.tab === tab && this.panel === 1 && this.borderId === option.id) {
        this.borderStripScroller.scrollToIndex(index, true, ScrollAlign.CENTER);
      }
    } else if (option.stock) {
      this.pick(option.stock);
      this.materialStripScroller.scrollToIndex(index, true, ScrollAlign.CENTER);
    }
    AppLog.record('material pager committed tab=' + tab + ' index=' + index + ' id=' + (option.id || 'none'));
  }

  @Builder
  materialPager(height: number) {
    MaterialPager({
      count: this.pickerPages().length, index: this.pagerIndex(),
      label: this.pickerPages()[this.fanVisible ? Math.round(this.fanPosition) : this.pagerIndex()]?.name ?? '',
      available: this.pagerReady(), rowHeight: height,
      onPreview: (position: number) => this.previewPager(position),
      onCommit: (index: number) => { this.commitPager(index); },
      onCancel: () => this.hideFan()
    })
  }

  private visibleFanPages(): MaterialPage[] {
    const first = Math.max(0, Math.floor(this.fanPosition) - 3);
    const last = Math.min(this.fanPages.length, Math.ceil(this.fanPosition) + 4);
    return this.fanPages.slice(first, last);
  }

  private fanPlacement(option: MaterialPage): FanPlacement {
    const index = this.fanPages.findIndex((page: MaterialPage) => page.id === option.id);
    return materialFanPlacement(index - this.fanPosition,
      Math.min(73, (this.windowWidth - 24) * 0.185, this.fanHeight * 0.34), index === Math.round(this.fanPosition));
  }

  @Builder
  fanCard(option: MaterialPage) {
    Stack({alignContent: Alignment.TopStart}) {
      Image($rawfile('material-pager/carrier.webp')).width('100%').height('100%').objectFit(ImageFit.Fill)
        .draggable(false)
      Stack() {
        if (option.border) {
          FrameBorderCard({
            preset: option.border, previewOnly: true, sourceRevision: this.borderSourceRevision,
            getSource: () => this.framingFor(option.border!) ? this.effectiveFull() : this.borderBase(),
            getFraming: () => this.framingFor(option.border!), getFilm: () => this.borderFilm(this.goodFilm)
          })
        } else if (option.stock) {
          this.cover(option.stock, ImageFit.Contain)
        }
      }.width('87.4%').height('69.6%').position({x: '6.3%', y: '9.5%'}).backgroundColor('#141313')
        .borderRadius(2).clip(true)
      Text(option.name).width('84%').height('14%').position({x: '8%', y: '82%'})
        .fontColor(this.fanPlacement(option).order >= 1000 ? '#FFDC9D' : '#E0CEC0')
        .fontSize(11).maxLines(2).textOverflow({overflow: TextOverflow.Ellipsis}).textAlign(TextAlign.Center)
    }.id('material-fan-card-' + (option.id || 'none'))
      .width(Math.min(154, (this.windowWidth - 24) * 0.39, this.fanHeight * 0.66)).aspectRatio(0.79)
      .opacity(this.fanPlacement(option).opacity).blur(this.fanPlacement(option).blur)
      .zIndex(this.fanPlacement(option).order)
      .scale({x: this.fanPlacement(option).scale, y: this.fanPlacement(option).scale})
      .rotate({angle: this.fanPlacement(option).angle})
      .translate({x: this.fanPlacement(option).x, y: this.fanPlacement(option).y - 6})
      .animation({duration: 105, curve: Curve.EaseOut})
  }

  @Builder
  materialFan() {
    Stack({alignContent: Alignment.Center}) {
      ForEach(this.visibleFanPages(), (option: MaterialPage) => { this.fanCard(option) },
        (option: MaterialPage) => option.id)
      Text((Math.round(this.fanPosition) + 1) + ' / ' + this.fanPages.length)
        .width('100%').height(15).align(Alignment.Center).textAlign(TextAlign.Center)
        .fontColor('#CAB8A8').fontSize(10).position({x: 0, y: Math.max(0, this.fanHeight - 15)}).zIndex(2000)
    }.width('100%').height(this.fanHeight).position({x: 0, y: 0}).id('material-fan')
      .clip(true).hitTestBehavior(HitTestMode.None).accessibilityLevel('no-hide-descendants')
      .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({y: 12})))
  }

  @Builder
  materialTabs() {
    Row() {
      ForEach(['胶片', '相纸', '边框', '调整'], (label: string, i: number) => {
        Button(label, {type: ButtonType.Normal}).id('editor-tab-' + i)
          .borderRadius(CORNER_RADIUS).layoutWeight(1).height(38).margin({left: 3, right: 3})
          .fontSize(15).fontWeight(this.tab === i ? FontWeight.Bold : FontWeight.Regular)
          .fontColor(this.tab === i ? '#FFDA9E' : '#ECE7E0')
          .backgroundColor(this.tab === i ? '#54432E' : '#302E2F').systemMaterial(this.tabMaterial)
          .enabled(i !== 1 || !this.filmProfile(this.film).reversal)
          .opacity(i === 1 && this.filmProfile(this.film).reversal ? 0.4 : 1)
          .accessibilityText(label + (this.tab === i ? '，已选中' : '')).onClick(() => this.changeTab(i))
      })
    }.margin({top: 8, bottom: 12})
  }

  @Builder
  batchControlBar() {
    Row({ space: 8 }) {
      Row({ space: 2 }) {
        Button('单张', { type: ButtonType.Normal })
          .id('batch-scope-single')
          .height(26).padding({ left: 12, right: 12 }).borderRadius(6)
          .fontSize(11.5).fontWeight(!this.syncAll ? FontWeight.Bold : FontWeight.Regular)
          .fontColor(!this.syncAll ? '#F5EFE8' : '#9E978F')
          .backgroundColor(!this.syncAll ? '#3D3A37' : Color.Transparent)
          .accessibilityText('单张模式，仅调整当前第 ' + (this.activeIndex + 1) + ' 张照片')
          .onClick(() => this.setBatchSyncMode(false))
        Button('整组', { type: ButtonType.Normal })
          .id('batch-scope-all')
          .height(26).padding({ left: 12, right: 12 }).borderRadius(6)
          .fontSize(11.5).fontWeight(this.syncAll ? FontWeight.Bold : FontWeight.Regular)
          .fontColor(this.syncAll ? '#FFDA9E' : '#9E978F')
          .backgroundColor(this.syncAll ? '#54432E' : Color.Transparent)
          .accessibilityText('整组模式，同步调整本组 ' + this.batchItems.length + ' 张照片，曝光和裁切保持独立')
          .onClick(() => this.setBatchSyncMode(true))
      }.padding(2).borderRadius(8).backgroundColor('#171718')
        .border({ width: 1, color: this.syncAll ? '#6E5838' : '#353331', radius: 8 })

      Blank().layoutWeight(1)

      Button('应用至同组', { type: ButtonType.Normal })
        .id('batch-apply-others')
        .height(30).padding({ left: 10, right: 10 }).borderRadius(8)
        .fontSize(11.5).fontWeight(FontWeight.Medium).fontColor('#FFDA9E')
        .backgroundColor('#2E2A25')
        .border({ width: 1, color: '#5A4A33', radius: 8 })
        .accessibilityText('将当前第 ' + (this.activeIndex + 1) + ' 张的冲印设置应用到同组其他 ' +
          (this.batchItems.length - 1) + ' 张照片')
        .onClick(() => this.openSyncSheet(this.activeIndex))
    }.width('100%').height(34).margin({ bottom: 4 }).id('batch-control-bar')
  }

  @Builder
  bottomPanel() {
    Column() {
      Button({type: ButtonType.Normal}) { Rect().width(36).height(4).radius(2).fill('#AEAAA3') }
        .id('material-dock-handle')
        .accessibilityText(this.panel === 0 ? '展开材料' : this.panel === 1 ? '展开材料库' : '收起材料库')
        .width('100%').height(HANDLE_HEIGHT).borderRadius(CORNER_RADIUS).backgroundColor('#201F20')
        .gesture(GestureGroup(GestureMode.Exclusive,
          PanGesture({direction: PanDirection.Vertical}).onActionStart(() => {
            this.dragStart = this.panelPosition;
          }).onActionUpdate(e => {
            const compact = this.compactHeight();
            const start = this.dragStart <= 1 ? COLLAPSED_HEIGHT + this.dragStart * (compact - COLLAPSED_HEIGHT) :
              compact + (this.dragStart - 1) * (this.windowHeight * 0.63 - compact);
            const height = start - e.offsetY;
            const pos = height <= compact ? (height - COLLAPSED_HEIGHT) / (compact - COLLAPSED_HEIGHT) :
              1 + (height - compact) / (this.windowHeight * 0.63 - compact);
            this.panelPosition = Math.max(-0.025, Math.min(2.08, pos));
          }).onActionEnd(e => {
            let target = Math.round(this.panelPosition);
            if (target === this.panel && (Math.abs(e.offsetY) > 40 || Math.abs(e.velocityY) > 520)) {
              const direction = Math.abs(e.velocityY) > 520 ? e.velocityY : e.offsetY;
              target += direction < 0 ? 1 : -1;
            }
            this.snapPanel(Math.max(0, Math.min(2, target)));
          }).onActionCancel(() => this.snapPanel(this.panel)),
          TapGesture().onAction(() => this.snapPanel(this.tab === BORDER_TAB && this.panel === 2 ? 1 : (this.panel + 1) % 3))
        ))
      if (this.panelPosition > 0.02 || this.panel !== 0) {
        if (this.isBatch()) {
          this.batchControlBar()
        }
        this.materialTabs()
        if (this.tab === BORDER_TAB) {
          this.borderPicker(false)
        } else if (this.tab === ADJUST_TAB) {
          Scroll() { Column() { this.adjustments() }.width('100%') }
            .layoutWeight(1).width('100%').align(Alignment.Top)
        } else {
          Stack({alignContent: Alignment.TopStart}) {
            Column() { this.compactMaterials() }
              .width('100%').height('100%').opacity(1 - this.libraryProgress())
              .hitTestBehavior(this.libraryProgress() < 0.5 ? HitTestMode.Default : HitTestMode.BLOCK_DESCENDANTS)
              .accessibilityLevel(this.libraryProgress() < 0.5 ? 'auto' : 'no-hide-descendants')
            Column() { this.materials(true) }
              .width('100%').height('100%').opacity(this.libraryProgress())
              .hitTestBehavior(this.libraryProgress() >= 0.5 ? HitTestMode.Default : HitTestMode.BLOCK_DESCENDANTS)
              .accessibilityLevel(this.libraryProgress() >= 0.5 ? 'auto' : 'no-hide-descendants')
          }.width('100%').layoutWeight(1).clip(true)
        }
      }
    }.enabled(!this.busy).width('100%').height(this.panelHeight() + this.getUIContext().px2vp(this.bottomInset))
      .scale({x: 1 - Math.min(0.018, Math.abs(this.panelPosition - Math.round(this.panelPosition)) * 0.04), y: 1,
        centerY: '100%'}).clip(true).padding({left: 12, right: 12, bottom: this.getUIContext().px2vp(this.bottomInset) + 8})
      .backgroundColor('#201F20').borderRadius({topLeft: CORNER_RADIUS, topRight: CORNER_RADIUS})
  }

  @Builder
  sidePanel() {
    Column() {
      if (this.isBatch()) {
        this.batchControlBar()
      }
      this.materialTabs()
      if (this.tab === BORDER_TAB) {
        this.borderPicker(true)
      } else if (this.tab === ADJUST_TAB) {
        Scroll() { Column() { this.adjustments() }.width('100%') }
          .layoutWeight(1).width('100%').align(Alignment.Top)
      } else {
        this.materials(true)
      }
    }.width(Math.min(400, Math.max(268, this.windowWidth * 0.38))).height('100%')
      .padding({left: 12, right: 12, top: this.isBatch() ? 8 : 0, bottom: 8}).backgroundColor('#201F20')
      .borderRadius(CORNER_RADIUS).clip(true).enabled(!this.busy)
  }

  @Builder
  importMenu() {
    Menu() {
      if (this.batchItems.length >= 1 && this.batchItems.length < BATCH_MAX_PHOTOS) {
        MenuItem({content: '从相册添加照片'}).contentFontColor('#F2ECE5')
          .enabled((!this.busy || this.importing) && !this.exportModalOpen && !!this.assets)
          .onClick(() => { this.choosePhoto(undefined, true); })
        MenuItem({content: '从文件添加照片'}).contentFontColor('#F2ECE5')
          .enabled((!this.busy || this.importing) && !this.exportModalOpen && !!this.assets)
          .onClick(() => { this.chooseFile(true); })
      }
      MenuItem({content: '从相册选择'}).contentFontColor('#F2ECE5')
        .enabled((!this.busy || this.importing) && !this.exportModalOpen && !!this.assets)
        .onClick(() => { this.choosePhoto(); })
      MenuItem({content: '从文件选择'}).contentFontColor('#F2ECE5')
        .enabled((!this.busy || this.importing) && !this.exportModalOpen && !!this.assets)
        .onClick(() => { this.chooseFile(); })
      MenuItem({content: '设置'}).contentFontColor('#F2ECE5').enabled((!this.busy || this.importing) && !this.exportModalOpen)
        .onClick(() => {
          this.cancelBatchPreload();
          this.stopImport();
          this.stopPreview(true);
          this.getUIContext().getRouter().pushUrl({url: 'pages/Settings'});
        })
    }.backgroundColor('#292829').radius(CORNER_RADIUS)
      .border({width: 0.5, color: '#50473F', radius: CORNER_RADIUS})
  }

  build() {
    Stack() {
    Column() {
      if (this.choosingPhoto) {
        FormatPhotoPicker({
          maxCount: this.pickerMaxCount,
          appendMode: this.pickerAppendMode,
          recipeLabel: this.pickerRecipeLabel(),
          onCancel: () => this.cancelPhoto(),
          onConfirm: (uris: string[]) => this.confirmPhotos(uris)
        })
      } else if (this.overviewOpen && this.isBatch()) {
        BatchContactSheet({
          items: $batchItems,
          activeIndex: this.activeIndex,
          batchRevision: this.batchRevision,
          thumbRevision: this.thumbRevision,
          wide: this.wide(),
          getThumb: (id: string) => this.getItemThumb(id),
          stockShortName: (id: string) => {
            const stock = this.films.find((s: Stock) => s.id === id);
            return stock ? this.shortName(stock) : id;
          },
          onClose: () => { this.setOverviewOpen(false); },
          onJumpToItem: (index: number) => {
            this.overviewOpen = false;
            this.overviewVisibleRange = undefined;
            void this.switchToPhoto(index);
          },
          onAddMore: () => {
            this.overviewOpen = false;
            this.overviewVisibleRange = undefined;
            this.choosePhoto(undefined, true);
          },
          onSyncToSelected: (selectedIndices: number[]) => {
            this.openSyncSheet(this.activeIndex, selectedIndices);
          },
          onRemoveSelected: (selectedIndices: number[]) => {
            this.removeBatchItems(selectedIndices);
          },
          onExportSelected: (selectedIndices: number[]) => {
            this.openExportConfirm(selectedIndices);
          },
          onVisibleRangeChange: (start: number, end: number) => {
            this.updateOverviewVisibleRange(start, end);
          }
        })
      } else if (this.framingOpen && this.original) {
        CropEditor({
          photo: this.effectiveFull(),
          sourceWidth: this.rawRotation ? this.heightPx : this.widthPx,
          sourceHeight: this.rawRotation ? this.widthPx : this.heightPx,
          geometry: this.framingFor(this.currentBorder()) ?? this.defaultFraming(),
          borderFraming: true,
          resetGeometry: () => this.defaultFraming(),
          onOpenCrop: () => { this.framingOpen = false; this.cropOpen = true; },
          onCancel: () => {
            this.framingOpen = false;
            if (this.isBatch()) this.scheduleBatchPreload(260);
          },
          onApply: (geometry: PhotoGeometry) => this.applyBorderFraming(geometry)
        })
      } else if (this.cropOpen && this.original) {
        CropEditor({
          photo: this.effectiveFull(),
          sourceWidth: this.rawRotation ? this.heightPx : this.widthPx,
          sourceHeight: this.rawRotation ? this.widthPx : this.heightPx,
          geometry: this.geometry,
          onCancel: () => {
            this.cropOpen = false;
            if (this.isBatch()) this.scheduleBatchPreload(260);
          },
          onApply: (geometry: PhotoGeometry) => this.applyGeometry(geometry)
        })
      } else {
      Row() {
        Button({type: ButtonType.Normal}) {
          Row({space: 5}) {
            Image($r('app.media.folder_icon')).width(15).height(15)
            Text('导入').fontSize(13).fontWeight(FontWeight.Medium).fontColor('#F2ECE5')
            Image($r('app.media.chevron')).width(11).height(11).rotate({angle: 90})
          }
        }.width(78).height(34).borderRadius(CORNER_RADIUS).backgroundColor('#2A2929')
          .bindMenu(this.importMenu, {borderRadius: CORNER_RADIUS,
            backgroundColor: '#292829', backgroundBlurStyle: BlurStyle.NONE})
        Text() {
          Span('Spektra').fontColor('#F1EDE7')
          Span('Lab').fontColor(this.wordmarkLabColor())
            .textShadow(this.wordmarkHoldProgress > 0 ? {
              radius: 4 + 12 * this.wordmarkHoldProgress,
              color: '#AAEFBD70',
              offsetX: 0,
              offsetY: 0
            } : { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 })
        }.fontSize(18).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center).layoutWeight(1)
          .height('100%').id('top-wordmark')
          .onTouch((event: TouchEvent) => this.handleWordmarkTouch(event))
        if (this.isBatch()) {
          Button('导出 (' + this.batchItems.length + ')', {type: ButtonType.Normal})
            .height(34).constraintSize({minWidth: 78}).padding({left: 12, right: 12})
            .borderRadius(CORNER_RADIUS).backgroundColor('#EFBD70')
            .fontSize(14).fontWeight(FontWeight.Medium).fontColor('#32271D')
            .enabled((!this.busy || this.importing) && !this.exportModalOpen)
            .onClick(() => {
              const all: number[] = [];
              for (let i = 0; i < this.batchItems.length; i++) all.push(i);
              this.openExportConfirm(all);
            })
        } else if (this.hasStagePhoto()) {
          SaveButton({icon: SaveIconStyle.LINES, text: SaveDescription.SAVE, buttonType: ButtonType.Normal})
            .width(78).height(34).borderRadius(CORNER_RADIUS).backgroundColor('#EFBD70')
            .iconSize(16).iconColor('#32271D').fontSize(14).fontColor('#32271D').textIconSpace(6)
            .enabled(this.canSave() || this.waitingForSaveGrant)
            .onClick((_event: ClickEvent, result: SaveButtonOnClickResult) => {
              if (result === SaveButtonOnClickResult.SUCCESS) {
                if (this.waitingForSaveGrant) this.resumeSaveAuthorization();
                else this.save();
              }
              else if (result === SaveButtonOnClickResult.TEMPORARY_AUTHORIZATION_FAILED) this.message = '保存授权失败，请重试';
            })
        } else { Blank().width(78) }
      }.height(54).width('100%').padding({left: 14, right: 14})
      if (this.rawSaveHint()) {
        Text(this.rawSaveHint()).id('raw-save-hint').fontSize(13).fontColor('#D9C4A8')
          .width('100%').textAlign(TextAlign.End).padding({left: 14, right: 14, bottom: 8})
      }
      Flex({direction: this.wide() ? FlexDirection.Row : FlexDirection.Column}) {
        Column() {
          if (this.importing) {
            Stack({alignContent: Alignment.Center}) {
              DevelopingFilm({prominent: true, label: '正在导入'})
            }.width('100%').layoutWeight(1).backgroundColor('#000000')
          } else if (this.hasStagePhoto()) { this.photo() }
          else if (this.batchItems.length > 0) {
            Stack({alignContent: Alignment.Center}) {
              Text('当前照片无法读取，可切换其他照片或移出本组').fontSize(14).fontColor('#E58C5A')
            }.width('100%').layoutWeight(1)
          }
          else {
            HomeGallery({ready: !this.busy && !this.rendering && this.assets.length > 0,
              currentIndex: $homeCardIndex, onSelect: (recipe: HomeRecipe) => this.choosePhoto(recipe)})
              .layoutWeight(1)
          }
          if (!this.importing && this.message && this.message !== '正在冲印' && this.message !== '正在保存') {
            Row() {
              Text(this.message).fontSize(14).fontColor('#ECEAE5').padding(8)
              if (this.message === '材料库加载失败') {
                this.action('重试', () => this.prepare())
              } else if (this.message === '冲印失败，请重试或更换材料') {
                this.action('重试', () => {
                  this.film = this.retryFilm; this.paper = this.retryPaper; this.values = this.retryValues.slice();
                  this.process();
                })
              }
            }
          }
          if (this.isBatch() && (this.wide() || (this.panel < 2 && this.panelPosition < 1.5))) {
            BatchFilmstrip({
              items: $batchItems,
              activeIndex: this.activeIndex,
              syncAll: this.syncAll,
              batchRevision: this.batchRevision,
              thumbRevision: this.thumbRevision,
              disabled: !!this.exportAttempt || this.exportModalOpen,
              getThumb: (id: string) => this.getItemThumb(id),
              onSelect: (index: number) => { void this.switchToPhoto(index); },
              onOpenOverview: () => { this.setOverviewOpen(true); },
              onAddMore: () => { this.choosePhoto(undefined, true); },
              onOpenSyncSheet: (sourceIndex: number) => { this.openSyncSheet(sourceIndex); },
              onResetItem: (index: number) => { void this.resetBatchItem(index); },
              onRemoveItem: (index: number) => { this.removeBatchItems([index]); },
              onVisibleRangeChange: (start: number, end: number) => {
                this.updateFilmstripVisibleRange(start, end);
              }
            }).margin(this.wide() ? { top: 8, right: 10 } : { left: 10, right: 10, top: 6, bottom: 6 })
          }
        }.layoutWeight(1).width('100%').height('100%')
        if (this.hasStagePhoto() || this.batchItems.length > 0) {
          if (this.wide()) { this.sidePanel() } else { this.bottomPanel() }
        }
      }.width('100%').layoutWeight(1)
      }
    }.width('100%').height('100%').onTouch((event: TouchEvent) => {
      if (event.type === TouchType.Down) this.cancelReviewPrompt();
    }).onAreaChange((_a, b) => {
        this.windowHeight = Number(b.height);
        this.windowWidth = Number(b.width) - this.getUIContext().px2vp(this.leftInset + this.rightInset);
        this.updateMaterialOrderHint();
      }).backgroundColor('#171819')
      .padding({top: this.topInset + 'px', left: this.leftInset + 'px', right: this.rightInset + 'px',
        bottom: !this.choosingPhoto && !this.cropOpen && !this.framingOpen && !this.overviewOpen &&
          (this.hasStagePhoto() || this.batchItems.length > 0) && !this.wide() ? 0 : this.bottomInset + 'px'})
      AppUpdates({ready: !this.busy && !this.rendering && !this.hasStagePhoto() && this.batchItems.length === 0 && !this.choosingPhoto && !!this.assets})
      if (this.syncSheetOpen && this.batchItems[this.syncSourceIndex]) {
        BatchSyncSheet({
          sourceIndex: this.syncSourceIndex,
          sourceHasMaterials: hasBatchMaterials(this.batchItems[this.syncSourceIndex]),
          sourceFilmLabel: this.batchItems[this.syncSourceIndex].film
            ? this.shortName(this.filmProfile(this.batchItems[this.syncSourceIndex].film)) : '',
          sourcePaperLabel: this.batchItems[this.syncSourceIndex].paper
            ? this.shortName(this.papers.find((s: Stock) => s.id === this.batchItems[this.syncSourceIndex].paper) ?? this.papers[0]) : '',
          sourceReversal: this.batchItems[this.syncSourceIndex].film
            ? this.filmProfile(this.batchItems[this.syncSourceIndex].film).reversal : false,
          sourceValues: this.batchItems[this.syncSourceIndex].values.slice(),
          sourceTone: this.batchItems[this.syncSourceIndex].tone.slice(),
          sourceBorderLabel: (this.borders.find((b: FrameBorder) => b.id === this.batchItems[this.syncSourceIndex].borderId) ?? NO_FRAME).name,
          sourceCropRatio: this.batchItems[this.syncSourceIndex].geometry.ratio,
          targetCount: this.syncTargetIndices.length,
          targetDescription: this.syncTargetDescription,
          onCancel: () => { this.syncSheetOpen = false; },
          onApply: (options: SyncOptions) => { void this.applySelectiveSync(options); }
        })
      }
      if (this.exportModalOpen) {
        BatchExportModal({
          modalState: this.exportModalState,
          exportFormat: this.exportFormat,
          exportQuality: this.exportQuality,
          targetCount: this.exportSummary.targetIndices.length,
          exportableCount: this.exportModalState === 'ready' ?
            this.exportTotalSteps - this.exportSavedCount - this.exportFailedCount : this.exportSummary.exportableIndices.length,
          skippedRawCount: this.exportSummary.skippedRawIndices.length,
          skippedUneditedCount: this.exportSummary.skippedUneditedIndices.length,
          skippedFailedCount: this.exportSummary.skippedFailedIndices.length,
          currentStep: this.exportCurrentStep,
          totalSteps: this.exportTotalSteps,
          savedCount: this.exportSavedCount,
          failedCount: this.exportFailedCount,
          cancelledRemaining: this.exportCancelledRemaining,
          currentName: this.exportCurrentName,
          currentStockLabel: this.exportCurrentStockLabel,
          currentStage: this.exportCurrentStage,
          thumbRevision: this.thumbRevision,
          failedNamesText: this.exportFailedNamesText,
          errorMessage: this.exportModalError,
          getCurrentThumb: () => this.getItemThumb(this.exportCurrentId),
          onSelectQuality: (q: ExportQuality) => { void this.selectExportQualityInline(q); },
          onStartExport: () => {
            if (this.exportModalState === 'ready') this.resumeBatchGrant();
            else void this.runBatchExport();
          },
          onResumeGrant: () => { this.resumeBatchGrant(); },
          onRetryFailed: () => { void this.runBatchExport(); },
          onCancelExport: () => { this.cancelBatchExport(); },
          onClose: () => { this.closeBatchExportModal(); }
        })
      }
      if (this.saveHelpOpen) {
        Column() {
          Text(this.hasMaterials() ? '保存时，SpektraLab 会按照片的原始分辨率重新冲印，将胶片色彩、颗粒、光晕等效果计算到完整画面中，再生成照片并写入相册。原图的像素越多，处理时间通常越长。' :
            'SpektraLab 正在从原始照片按当前编辑效果生成图片，并写入相册。')
            .fontSize(14).lineHeight(22).fontColor('#F2ECE5').padding(20)
            .width('85%').constraintSize({maxWidth: 340})
            .backgroundColor('#353436').borderRadius(CORNER_RADIUS)
            .id('save-help-message')
        }.width('100%').height('100%').justifyContent(FlexAlign.Center)
          .backgroundColor('#66000000').id('save-help-overlay')
          .onClick(() => { this.saveHelpOpen = false; })
      }
    }.width('100%').height('100%')
  }
}
