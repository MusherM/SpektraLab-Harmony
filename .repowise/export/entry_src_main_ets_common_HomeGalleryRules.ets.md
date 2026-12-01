# 文件: entry/src/main/ets/common/HomeGalleryRules.ets

# entry/src/main/ets/common/HomeGalleryRules.ets

## 概览

`HomeGalleryRules.ets` 定义了 `homeDisplayCount`, `homePageCount` 和 `homeCardScale`。 该文件 被 `entry/src/main/ets/pages/HomeGallery.ets` 和 `scripts/test-home-gallery-rules.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function homePageCount(total: number, displayCount: number) -> number`
- `function homeDisplayCount(width: number, total: number) -> number`
- `function homeCardScale(position: number, displayCount: number) -> number`

## 调用方

- `entry/src/main/ets/pages/HomeGallery.ets`
- `scripts/test-home-gallery-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-17。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
