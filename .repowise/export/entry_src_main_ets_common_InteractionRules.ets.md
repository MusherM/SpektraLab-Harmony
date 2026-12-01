# 文件: entry/src/main/ets/common/InteractionRules.ets

# entry/src/main/ets/common/InteractionRules.ets

## 概览

`InteractionRules.ets` 定义了 `VersionTapSequence` 和 `horizontalAdjustment`。 该文件 被 `entry/src/main/ets/pages/Index.ets`, `entry/src/main/ets/pages/Settings.ets` 和 `scripts/test-interaction-rules.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function horizontalAdjustment(offsetX: number, offsetY: number) -> boolean`
- `class VersionTapSequence`
  - `reset() -> void`
  - `tap(now: number) -> boolean`

## 调用方

- `entry/src/main/ets/pages/Index.ets`, `entry/src/main/ets/pages/Settings.ets`
- `scripts/test-interaction-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-09。 **MusherM** 编写了当前 100% 的代码行（占提交数的 100%）。
