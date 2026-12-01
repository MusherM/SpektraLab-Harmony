# 文件: entry/src/main/ets/common/MaterialPagerRules.ets

# entry/src/main/ets/common/MaterialPagerRules.ets

## 概览

`MaterialPagerRules.ets` 定义了 `FanPlacement`, `materialPagerWidth`, `materialExpandedPagerWidth` 和 其余 9 项。 该文件 被 `entry/src/main/ets/pages/Index.ets`, `entry/src/main/ets/pages/MaterialPager.ets` 和 `scripts/test-material-pager-rules.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function materialFanPlacement(offset: number, pitch: number, selected: boolean) -> FanPlacement`
- `function materialDotWindowStart(count: number, index: number) -> number`
- `function materialExpandedPagerWidth(availableWidth: number) -> number`
- `function materialExpandedPagePosition(x, startX, startIndex, availableWidth, count) -> number`
- `function materialDotSize(page: number, first: number, visible: number, count: number) -> number`
- `function materialDotX(page: number, count: number, index: number, width: number) -> number`
- `function materialPagerWidth(count: number) -> number`
- `function materialDotPageAt(x: number, width: number, count: number, index: number) -> number`
- `interface FanPlacement`
- `MATERIAL_PAGER_INSET: number = 12`
- `MATERIAL_PAGER_VISIBLE_DOTS: number = 7`
- `MATERIAL_PAGER_ACTIVE_WIDTH: number = 17`

## 调用方

- `entry/src/main/ets/pages/Index.ets`, `entry/src/main/ets/pages/MaterialPager.ets`
- `scripts/test-material-pager-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-24。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
