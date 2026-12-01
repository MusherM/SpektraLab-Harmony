# 文件: entry/src/main/ets/pages/BatchContactSheet.ets

# entry/src/main/ets/pages/BatchContactSheet.ets

## 概览

`BatchContactSheet.ets` 定义了 `BatchContactSheet`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/BatchRules.ets` 和 `entry/src/main/ets/common/EditorTheme.ets`。 该文件 属于 Application 层。

## 公共 API

- `class BatchContactSheet`
  - `stockShortName(id: string)`
  - `onClose()`
  - `onJumpToItem()`
  - `onAddMore()`
  - `onSyncToSelected()`
  - `onRemoveSelected()`
  - `onExportSelected()`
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
