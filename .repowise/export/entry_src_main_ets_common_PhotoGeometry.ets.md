# 文件: entry/src/main/ets/common/PhotoGeometry.ets

# entry/src/main/ets/common/PhotoGeometry.ets

## 概览

`PhotoGeometry.ets` 定义了 `PhotoGeometry`, `fullPhoto`, `hasCrop` 和 其余 6 项。 该文件 被 5 个文件导入。 其中 3 个位于 `entry/src/main/ets/common`。

该文件 导入了 `entry/src/main/ets/common/PhotoPixels.ets` 和 `entry/src/main/ets/common/RawOrientation.ets`。 该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function fullPhoto() -> PhotoGeometry`
- `function editedPhoto(photo: image.PixelMap, geometry: PhotoGeometry) -> image.PixelMap | undefined`
- `function geometryMap(rgba, width, height, orientation, geometry) -> image.PixelMap`
- `function selectRatio(g: PhotoGeometry, ratio: string, imageAspect: number) -> PhotoGeometry`
- `function hasCrop(geometry: PhotoGeometry) -> boolean`
- `function lockedRatio(ratio: string, imageAspect: number) -> number`
- `interface PhotoGeometry`
- `function turnPhoto(g: PhotoGeometry, clockwise: boolean) -> PhotoGeometry`
- `function cropRegion(g: PhotoGeometry, width: number, height: number) -> image.Region`

## 调用方

- `entry/src/main/ets/common/BatchCacheRules.ets`, `entry/src/main/ets/common/BatchRules.ets`, `entry/src/main/ets/common/BorderFraming.ets`
- `entry/src/main/ets/pages/CropEditor.ets`, `entry/src/main/ets/pages/Index.ets`

## 依赖

- `entry/src/main/ets/common/PhotoPixels.ets`, `entry/src/main/ets/common/RawOrientation.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-20。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
