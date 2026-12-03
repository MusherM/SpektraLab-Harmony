# 文件: entry/src/main/ets/common/BatchCacheRules.ets

# entry/src/main/ets/common/BatchCacheRules.ets

## 概览

`BatchCacheRules.ets` 定义了 `BrowseDirection`, `PrecomputeStage`, `PrecomputeOrderMode` 和 其余 36 项。 该文件 被 `entry/src/main/ets/pages/Index.ets` 和 `scripts/test-batch-rules.mjs` 导入。

该文件 导入了 `entry/src/main/ets/common/BatchRules.ets`, `entry/src/main/ets/common/BorderFraming.ets` 和 `entry/src/main/ets/common/PhotoGeometry.ets`。 该文件 属于 照片编辑工具 层，并被其他层导入。

## 公共 API

- `function evaluatePhotoCacheReadiness(item, snapshot, expected) -> PhotoCacheReadiness`
- `function directionalNeighborIndices(…) -> number[]`
- `function computeExpectedCacheKeys(item, toneOnlyKey, borderFilmName) -> ExpectedPhotoCacheKeys`
- `function isFinalLayerReady(item, snapshot, expected) -> boolean`
- `function geometryCacheKey(g: PhotoGeometry) -> string`
- `function renderCacheKey(film: string, paper: string, values: number[]) -> string`
- `function planPrecomputeCandidates(…) -> PrecomputeCandidate[]`
- `function tonedCacheKey(baseKey: string, toneKey: string) -> string`
- `function estimatePixelMapBytes(width: number, height: number) -> number`
- `function resolveFinalCacheLayer(expected: ExpectedPhotoCacheKeys) -> FinalCacheLayer`
- `class LruCacheIndex`
  - `evictableIdsWithPins(pinnedIds: Set<string>, extraItems: number = 0, extraBytes: number = 0) -> string[]`
  - `constructor(maxItems: number, maxBytes: number)`
  - `size() -> number`
  - `totalBytes() -> number`
  - `has(id: string) -> boolean`
  - `touch(id: string, bytes: number) -> void`
  - `updateBytes(id: string, bytes: number) -> void`
  - `remove(id: string) -> boolean`
  - `clear() -> void`
  - `evictableIds(pinnedId?: string) -> string[]`
  - `keysOldestFirst() -> string[]`
- `function framedCacheKey(baseKey, geomKey, borderId, borderFilm, framingKey) -> string`
- `function framingCacheKey(borderId: string, angle: number, framings: Map<string, BorderFraming>) -> string`
- `function resolveBrowseDirection(previousIndex: number, currentIndex: number) -> BrowseDirection`
- `function isSnapshotCompacted(snapshot: CachedPhotoKeysSnapshot, expected: ExpectedPhotoCacheKeys) -> boolean`
- `function isPhotoFullyPrecomputed(readiness: PhotoCacheReadiness | undefined) -> boolean`
- `function preloadCandidateIndices(items, activeIndex, cachedIds, inFlightIds, maxCount, direction) -> number[]`
- `BATCH_STAGE_CACHE_MAX_ITEMS: number = 2`
- `BATCH_STAGE_CACHE_MAX_BYTES: number = 48 * 1024 * 1024`
- `BORDER_OVERLAY_CACHE_MAX_ITEMS: number = 4`
- `BATCH_PRELOAD_MAX_AHEAD: number = 19`
- `BATCH_HOT_PIN_WINDOW: number = 1`
- `BATCH_HOT_RAM_CACHE_COUNT: number = 1`
- `BATCH_PRECOMPUTE_MAX_UNCOMPACTED: number = 1`
- `BATCH_PRECOMPUTE_RAW_MAX_UNCOMPACTED: number = 1`
- `BATCH_PRECOMPUTE_PHOTO_DECODE_CONCURRENCY: number = 1`
- `BATCH_PRECOMPUTE_RAW_DECODE_CONCURRENCY: number = 1`
- `BATCH_PRECOMPUTE_RENDER_CONCURRENCY: number = 1`
- `BATCH_PRECOMPUTE_POSTPROCESS_CONCURRENCY: number = 1`
- `type BrowseDirection`
- `type PrecomputeStage`
- `type PrecomputeOrderMode`
- `type FinalCacheLayer`
- `interface VisibleIndexRange`
- `interface PrecomputeOrderContext`
- `interface ExpectedPhotoCacheKeys`
- `interface CachedPhotoKeysSnapshot`
- `interface PhotoCacheReadiness`
- `interface PrecomputeCandidate`

## 调用方

- `entry/src/main/ets/pages/Index.ets`
- `scripts/test-batch-rules.mjs`

## 依赖

- `entry/src/main/ets/common/BorderFraming.ets`, `entry/src/main/ets/common/PhotoGeometry.ets`, `entry/src/main/ets/common/BatchRules.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
