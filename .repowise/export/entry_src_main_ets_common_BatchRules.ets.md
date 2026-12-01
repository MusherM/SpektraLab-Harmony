# 文件: entry/src/main/ets/common/BatchRules.ets

# entry/src/main/ets/common/BatchRules.ets

## 概览

`BatchRules.ets` 定义了 `Stock`, `SyncOptions`, `BatchPhotoState` 和 其余 26 项。 该文件 被 7 个文件导入。 其中 5 个位于 `entry/src/main/ets/pages`。

该文件 导入了 `entry/src/main/ets/common/BorderFraming.ets`, `entry/src/main/ets/common/PhotoGeometry.ets` 和 `entry/src/main/ets/common/ToneAdjustments.ets`。 该文件 属于 照片编辑通用逻辑 层，并被其他层导入。

## 公共 API

- `function hasBatchMaterials(item: BatchPhotoState) -> boolean`
- `function createBatchPhoto(…) -> BatchPhotoState`
- `function hasBatchTone(item: BatchPhotoState) -> boolean`
- `function hasBatchGeometry(item: BatchPhotoState) -> boolean`
- `function isKnownRawFilename(name: string) -> boolean`
- `function clonePhotoGeometry(g: PhotoGeometry) -> PhotoGeometry`
- `function mergeBatchUris(existingUris, incomingUris, maxCount) -> MergeBatchResult`
- `function countUnsavedPhotos(items: BatchPhotoState[]) -> number`
- `function defaultSyncOptions() -> SyncOptions`
- `function isKnownPhotoFilename(name: string) -> boolean`
- `function canExportBatchItem(item: BatchPhotoState) -> boolean`
- `function applyStockPickToItem(item, stock, films, papers, defaultFilm, defaultPaper) -> boolean`
- `function shouldLiveSyncAdjustment(index: number) -> boolean`
- `function applyAdjustmentToItem(item: BatchPhotoState, index: number, value: number) -> boolean`
- `function applyToneToItem(item: BatchPhotoState, toneIndex: number, value: number) -> boolean`
- `function summarizeBatchExport(items: BatchPhotoState[], selectedIndices?: number[]) -> BatchExportSummary`
- `function emptyPhotoGeometry() -> PhotoGeometry`
- `function applyBorderToItem(item: BatchPhotoState, borderId: string) -> boolean`
- `function resetBatchPhoto(item: BatchPhotoState, defaultPaper: string) -> void`
- `function applySyncFromSource(…) -> boolean`
- `function nextActiveIndexAfterRemoval(currentIndex: number, totalCount: number, removedIndices: number[]) -> number`
- `function geometryEquals(a: PhotoGeometry, b: PhotoGeometry) -> boolean`
- `BATCH_MAX_PHOTOS: number = 20`
- `DEFAULT_BATCH_VALUES: number[] = [0, 1, 1, 1]`
- `interface Stock`
- `interface SyncOptions`
- `interface BatchPhotoState`
- `interface MergeBatchResult`
- `interface BatchExportSummary`

## 调用方

- `entry/src/main/ets/pages/BatchContactSheet.ets`, `entry/src/main/ets/pages/BatchFilmstrip.ets`, `entry/src/main/ets/pages/BatchSyncSheet.ets`, `entry/src/main/ets/pages/FormatPhotoPicker.ets`, `entry/src/main/ets/pages/Index.ets`
- `entry/src/main/ets/common/BatchCacheRules.ets`
- `scripts/test-batch-rules.mjs`

## 依赖

- `entry/src/main/ets/common/BorderFraming.ets`, `entry/src/main/ets/common/PhotoGeometry.ets`, `entry/src/main/ets/common/ToneAdjustments.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
