# 文件: entry/src/main/ets/pages/FrameBorders.ets

# entry/src/main/ets/pages/FrameBorders.ets

## 概览

`FrameBorders.ets` 定义了 `FrameBorder`, `availableFrameBorders`, `borderAperture` 和 其余 5 项。 该文件 被 `entry/src/main/ets/pages/FrameBorderCard.ets` 和 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/BorderFraming.ets` 和 `entry/src/main/ets/pages/FilmFrame.ets`。 该文件 属于 Application 层。

## 公共 API

- `function composeBorder(…) -> image.PixelMap`
- `function borderAperture(border: FrameBorder, index: number = 0) -> number`
- `function loadBorderOverlay(resources, border, longest) -> Promise<image.PixelMap | undefined>`
- `function availableFrameBorders(resources: resourceManager.ResourceManager) -> FrameBorder[]`
- `interface FrameBorder`
- `FILM_RAIL: string = 'film-rail'`
- `NO_FRAME: FrameBorder = { id: '', name: '无边框', width: 0, height: 0, windows: [] }`
- `BUILT_IN_FRAME_BORDERS: FrameBorder[] = […]`

## 调用方

- `entry/src/main/ets/pages/FrameBorderCard.ets`, `entry/src/main/ets/pages/Index.ets`

## 依赖

- `entry/src/main/ets/common/BorderFraming.ets`
- `entry/src/main/ets/pages/FilmFrame.ets`

## 变更历史

历史共有 2 次提交，近 90 天有 2 次。 最近一次提交于 2026-11-24。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `scripts/test-border-framing.mjs`: 共同提交 2 次 (最近一次共同修改于 2026-11-24)
