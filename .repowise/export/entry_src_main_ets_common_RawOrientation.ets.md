# 文件: entry/src/main/ets/common/RawOrientation.ets

# entry/src/main/ets/common/RawOrientation.ets

## 概览

`RawOrientation.ets` 定义了 `orientedPixelMap` 和 `rawPreviewRotation`。 该文件 被 `entry/src/main/ets/common/PhotoGeometry.ets` 和 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/RawOrientationRules.ets`。 该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function orientedPixelMap(rgba, width, height, rotation, editable) -> image.PixelMap`
- `function rawPreviewRotation(fd: number, display: ArrayBuffer, width: number, height: number) -> Promise<number>`

## 调用方

- `entry/src/main/ets/common/PhotoGeometry.ets`
- `entry/src/main/ets/pages/Index.ets`

## 依赖

- `entry/src/main/ets/common/RawOrientationRules.ets`

## 变更历史

历史共有 3 次提交，近 90 天有 3 次。 最近一次提交于 2026-11-23。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。 该文件是本仓库的变更热点之一。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/common/ReleaseNotes.ets`: 共同提交 3 次 (最近一次共同修改于 2026-11-23)
