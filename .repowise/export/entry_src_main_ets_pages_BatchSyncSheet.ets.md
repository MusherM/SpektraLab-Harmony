# 文件: entry/src/main/ets/pages/BatchSyncSheet.ets

# entry/src/main/ets/pages/BatchSyncSheet.ets

## 概览

`BatchSyncSheet.ets` 定义了 `BatchSyncSheet`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/BatchRules.ets`, `entry/src/main/ets/common/EditorTheme.ets` 和 `entry/src/main/ets/common/ToneAdjustments.ets`。 该文件 属于 发布记录与应用 层。

## 公共 API

- `class BatchSyncSheet`
  - `onCancel()`
  - `onApply()`
  - `optionRow(title: string, detail: string, checked: boolean, enabled: boolean, onToggle: () => void)`
  - `aboutToAppear() -> void`
  - `build()`

## 调用方

- `entry/src/main/ets/pages/Index.ets`

## 依赖

- `entry/src/main/ets/common/BatchRules.ets`, `entry/src/main/ets/common/EditorTheme.ets`, `entry/src/main/ets/common/ToneAdjustments.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
