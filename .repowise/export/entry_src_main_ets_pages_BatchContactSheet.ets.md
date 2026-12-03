# 文件: entry/src/main/ets/pages/BatchContactSheet.ets

# entry/src/main/ets/pages/BatchContactSheet.ets

## 概览

`BatchContactSheet.ets` 定义了 `BatchContactSheet`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/BatchRules.ets` 和 `entry/src/main/ets/common/EditorTheme.ets`。 该文件 属于 版本发布资料 层。

## 公共 API

- `class BatchContactSheet`
  - `stockShortName(id: string)`
  - `onClose()`
  - `onJumpToItem()`
  - `onAddMore()`
  - `onSyncToSelected()`
  - `onRemoveSelected()`
  - `onExportSelected()`
  - `onVisibleRangeChange()`
  - `getThumb()`
  - `build()`
- `BatchContactTile`
  - `getThumb()`
  - `onCardClick()`
  - `onCheckClick()`
  - `build()`

## 调用方

- `entry/src/main/ets/pages/Index.ets`

## 依赖

- `entry/src/main/ets/common/BatchRules.ets`, `entry/src/main/ets/common/EditorTheme.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
