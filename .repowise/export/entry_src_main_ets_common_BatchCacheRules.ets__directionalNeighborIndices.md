# 符号: entry/src/main/ets/common/BatchCacheRules.ets::directionalNeighborIndices

# directionalNeighborIndices

**预估复杂度:** 25

```
function directionalNeighborIndices(
  length: number,
  activeIndex: number,
  direction: BrowseDirection,
  maxWindow: number = BATCH_PRELOAD_MAX_AHEAD,
  isSkippable?: (index: number) => boolean,
  context?: PrecomputeOrderContext
) -> number[]
```

## 概览

`directionalNeighborIndices` 是在 `entry/src/main/ets/common/BatchCacheRules.ets` 中定义的 function，暂无文档注释。

## 使用位置

在 13 处已解析的调用位置被使用。

- `planPrecomputeCandidates` 位于 `entry/src/main/ets/common/BatchCacheRules.ets`
- `preloadCandidateIndices` 位于 `entry/src/main/ets/common/BatchCacheRules.ets`
- `buildProtectedCachePins` 位于 `entry/src/main/ets/pages/Index.ets`
- `getHotRamNeighborIds` 位于 `entry/src/main/ets/pages/Index.ets`
- 模块顶层代码 位于 `scripts/test-batch-rules.mjs`
- `fullFrom0` 位于 `scripts/test-batch-rules.mjs`
- `fullFwd5` 位于 `scripts/test-batch-rules.mjs`
- `fullRev12` 位于 `scripts/test-batch-rules.mjs`
- `gazeCenteredFwd5` 位于 `scripts/test-batch-rules.mjs`
- `gazeScrolledFrom0` 位于 `scripts/test-batch-rules.mjs`
- `gazeScrolledFwd5` 位于 `scripts/test-batch-rules.mjs`
- `overviewScrolled` 位于 `scripts/test-batch-rules.mjs`
- `overviewTop` 位于 `scripts/test-batch-rules.mjs`