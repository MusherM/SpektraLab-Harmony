# 文件: entry/src/main/ets/pages/CropEditor.ets

# entry/src/main/ets/pages/CropEditor.ets

## 概览

`CropEditor.ets` 定义了 `CropEditor`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/BorderFraming.ets`, `entry/src/main/ets/common/EditorTheme.ets` 和 `entry/src/main/ets/common/PhotoGeometry.ets`。 该文件 属于 Application 层。

## 公共 API

- `class CropEditor`
  - `onApply()`
  - `rotateButton(clockwise: boolean)`
  - `toolDock()`
  - `handle(horizontal: number, vertical: number)`
  - `cropCanvas()`
  - `onOpenCrop()`
  - `onCancel()`
  - `ratioMenu()`
  - `build()`

## 调用方

- `entry/src/main/ets/pages/Index.ets`

## 依赖

- `entry/src/main/ets/common/EditorTheme.ets`, `entry/src/main/ets/common/PhotoGeometry.ets`, `entry/src/main/ets/common/BorderFraming.ets`

## 变更历史

历史共有 2 次提交，近 90 天有 2 次。 最近一次提交于 2026-11-23。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
