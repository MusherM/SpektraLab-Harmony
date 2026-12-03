# 符号: entry/src/main/ets/common/BatchCacheRules.ets::evaluatePhotoCacheReadiness

# evaluatePhotoCacheReadiness

**预估复杂度:** 21

```
function evaluatePhotoCacheReadiness(
  item: BatchPhotoState,
  snapshot: CachedPhotoKeysSnapshot | undefined,
  expected: ExpectedPhotoCacheKeys
) -> PhotoCacheReadiness
```

## 概览

`evaluatePhotoCacheReadiness` 是在 `entry/src/main/ets/common/BatchCacheRules.ets` 中定义的 function，暂无文档注释。

## 使用位置

在 15 处已解析的调用位置被使用。

- `invalidateCachedDerived` 位于 `entry/src/main/ets/pages/Index.ets`
- `pumpBatchPrecompute` 位于 `entry/src/main/ets/pages/Index.ets`
- 模块顶层代码 位于 `scripts/test-batch-rules.mjs`
- `rBorderStale` 位于 `scripts/test-batch-rules.mjs`
- `rCompactedBorderStale` 位于 `scripts/test-batch-rules.mjs`
- `rCompactedFilmStale` 位于 `scripts/test-batch-rules.mjs`
- `rDecodedOnly` 位于 `scripts/test-batch-rules.mjs`
- `rFilmStale` 位于 `scripts/test-batch-rules.mjs`
- `rFull` 位于 `scripts/test-batch-rules.mjs`
- `rJpgOrigToFilm` 位于 `scripts/test-batch-rules.mjs`
- `rPreviewAddTone` 位于 `scripts/test-batch-rules.mjs`
- `rPreviewOnly` 位于 `scripts/test-batch-rules.mjs`
- `rRawOrigToFilm` 位于 `scripts/test-batch-rules.mjs`
- `rTonedAddBorder` 位于 `scripts/test-batch-rules.mjs`
- `rUndecoded` 位于 `scripts/test-batch-rules.mjs`