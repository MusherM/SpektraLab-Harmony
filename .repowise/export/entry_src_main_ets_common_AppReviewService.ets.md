# 文件: entry/src/main/ets/common/AppReviewService.ets

# entry/src/main/ets/common/AppReviewService.ets

## 概览

`AppReviewService.ets` 定义了 `AppReviewService`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/AppLog.ets` 和 `entry/src/main/ets/common/ReviewRules.ets`。 该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `class AppReviewService`
  - `recordExport(context: common.UIAbilityContext) -> void`
  - `requestIfEligible(context: common.UIAbilityContext) -> Promise<void>`

## 调用方

- `entry/src/main/ets/pages/Index.ets`

## 依赖

- `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/ReviewRules.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-24。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
