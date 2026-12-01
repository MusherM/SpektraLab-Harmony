# 文件: entry/src/main/ets/pages/Credits.ets

# entry/src/main/ets/pages/Credits.ets

## 概览

`Credits.ets` 被 `scripts/test-credits-rules.mjs` 导入。

该文件 导入了 `entry/src/main/ets/common/CreditsRules.ets` 和 `entry/src/main/ets/common/MaterialOrder.ets`。 该文件 属于 版本发布与应用 层，并被其他层导入。

## 公共 API

- `Credits`
  - `sprocketRow()`
  - `filmFrameCell(frame: CreditsFilmFrame)`
  - `aboutToAppear() -> void`
  - `aboutToDisappear() -> void`
  - `onBackPress() -> boolean`
  - `build()`

## 调用方

- `scripts/test-credits-rules.mjs`

## 依赖

- `entry/src/main/ets/common/MaterialOrder.ets`, `entry/src/main/ets/common/CreditsRules.ets`

## 变更历史

历史共有 2 次提交，近 90 天有 2 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 92% 的代码行（占提交数的 50%）。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/pages/Index.ets`: 共同提交 2 次 (最近一次共同修改于 2026-12-01)
