# 文件: entry/src/main/ets/common/BorderFraming.ets

# entry/src/main/ets/common/BorderFraming.ets

## 概览

`BorderFraming.ets` 定义了 `BorderFraming`, `centeredBorderFraming`, `framingForWindow` 和 其余 2 项。 该文件 被 7 个文件导入。 其中 4 个位于 `entry/src/main/ets/pages`。

该文件 导入了 `entry/src/main/ets/common/PhotoGeometry.ets`。 该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function framingForWindow(framing, aperture, referenceAperture, fullAspect) -> PhotoGeometry`
- `function centeredBorderFraming(bounds: PhotoGeometry, aperture: number, fullAspect: number) -> PhotoGeometry`
- `function resizeBorderFraming(start: PhotoGeometry, scale: number, minWidth: number, minHeight: number) -> PhotoGeometry`
- `function framingInSource(framing: PhotoGeometry) -> PhotoGeometry`
- `interface BorderFraming`

## 调用方

- `entry/src/main/ets/pages/CropEditor.ets`, `entry/src/main/ets/pages/FrameBorderCard.ets`, `entry/src/main/ets/pages/FrameBorders.ets`, `entry/src/main/ets/pages/Index.ets`
- `entry/src/main/ets/common/BatchCacheRules.ets`, `entry/src/main/ets/common/BatchRules.ets`
- `scripts/test-border-framing.mjs`

## 依赖

- `entry/src/main/ets/common/PhotoGeometry.ets`

## 变更历史

历史共有 2 次提交，近 90 天有 2 次。 最近一次提交于 2026-11-24。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
