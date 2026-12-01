# 文件: entry/src/main/ets/common/ReviewRules.ets

# entry/src/main/ets/common/ReviewRules.ets

## 概览

`ReviewRules.ets` 定义了 `ReviewProgress`, `recordReviewExport`, `canRequestReview` 和 其余 2 项。 该文件 被 `entry/src/main/ets/common/AppReviewService.ets` 和 `scripts/test-review-rules.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function recordReviewExport(progress: ReviewProgress, day: number) -> boolean`
- `function canRequestReview(progress: ReviewProgress, now: number, versionCode: number) -> boolean`
- `function isAlreadyReviewed(code: number) -> boolean`
- `REVIEW_COOLDOWN_MS: number = 30 * 24 * 60 * 60 * 1000`
- `interface ReviewProgress`

## 调用方

- `entry/src/main/ets/common/AppReviewService.ets`
- `scripts/test-review-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-24。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
