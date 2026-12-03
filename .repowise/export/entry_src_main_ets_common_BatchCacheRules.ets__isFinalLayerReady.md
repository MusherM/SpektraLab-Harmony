# 符号: entry/src/main/ets/common/BatchCacheRules.ets::isFinalLayerReady

# isFinalLayerReady

```
function isFinalLayerReady(
  item: BatchPhotoState,
  snapshot: CachedPhotoKeysSnapshot,
  expected: ExpectedPhotoCacheKeys
) -> boolean
```

## 概览

`isFinalLayerReady` 是在 `entry/src/main/ets/common/BatchCacheRules.ets` 中定义的 function，暂无文档注释。

## 使用位置

在 10 处已解析的调用位置被使用。

- `evaluatePhotoCacheReadiness` 位于 `entry/src/main/ets/common/BatchCacheRules.ets`
- `compactCachedEntry` 位于 `entry/src/main/ets/pages/Index.ets`
- `hasPendingBatchPrecompute` 位于 `entry/src/main/ets/pages/Index.ets`
- `loadActiveBatchItem` 位于 `entry/src/main/ets/pages/Index.ets`
- `pumpBatchPrecompute` 位于 `entry/src/main/ets/pages/Index.ets`
- `restoreCachedBatchItem` 位于 `entry/src/main/ets/pages/Index.ets`
- `spillColdEntriesToDisk` 位于 `entry/src/main/ets/pages/Index.ets`
- `spillEntryToDisk` 位于 `entry/src/main/ets/pages/Index.ets`
- `startPrecomputeFilmRender` 位于 `entry/src/main/ets/pages/Index.ets`
- 模块顶层代码 位于 `scripts/test-batch-rules.mjs`