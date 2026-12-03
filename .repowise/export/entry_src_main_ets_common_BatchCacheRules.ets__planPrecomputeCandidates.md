# 符号: entry/src/main/ets/common/BatchCacheRules.ets::planPrecomputeCandidates

# planPrecomputeCandidates

**预估复杂度:** 9

```
function planPrecomputeCandidates(
  items: BatchPhotoState[],
  activeIndex: number,
  direction: BrowseDirection,
  readinessById: Map<string, PhotoCacheReadiness>,
  inFlightIds: Set<string>,
  windowSize: number = BATCH_PRELOAD_MAX_AHEAD,
  context?: PrecomputeOrderContext
) -> PrecomputeCandidate[]
```

## 概览

`planPrecomputeCandidates` 是在 `entry/src/main/ets/common/BatchCacheRules.ets` 中定义的 function，暂无文档注释。

## 使用位置

在 7 处已解析的调用位置被使用。

- `pumpBatchPrecompute` 位于 `entry/src/main/ets/pages/Index.ets`
- `plan20` 位于 `scripts/test-batch-rules.mjs`
- `planFwd` 位于 `scripts/test-batch-rules.mjs`
- `planOverview` 位于 `scripts/test-batch-rules.mjs`
- `planRev` 位于 `scripts/test-batch-rules.mjs`
- `planStage3` 位于 `scripts/test-batch-rules.mjs`
- `rawPlan` 位于 `scripts/test-batch-rules.mjs`