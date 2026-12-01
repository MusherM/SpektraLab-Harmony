# 文件: entry/src/main/ets/common/AppLog.ets

# entry/src/main/ets/common/AppLog.ets

## 概览

`AppLog.ets` 定义了 `AppLog`。 该文件 被 10 个文件导入。 其中 6 个位于 `entry/src/main/ets/pages`。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `class AppLog`
  - `record(event: string) -> void`
  - `failure(event: string, error: BusinessError) -> void`
  - `start(dir: string) -> void`
  - `snapshot(ctx: common.UIAbilityContext) -> string`

## 调用方

- `entry/src/main/ets/pages/AppUpdates.ets`, `entry/src/main/ets/pages/Feedback.ets`, `entry/src/main/ets/pages/FormatPhotoPicker.ets`, `entry/src/main/ets/pages/FrameBorderCard.ets`, `entry/src/main/ets/pages/HomeGallery.ets`, `entry/src/main/ets/pages/Index.ets`
- `entry/src/main/ets/common/AppReviewService.ets`, `entry/src/main/ets/common/AppUpdateService.ets`, `entry/src/main/ets/common/SelectionHaptics.ets`
- `entry/src/main/ets/entryability/EntryAbility.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-09。 **MusherM** 编写了当前 100% 的代码行（占提交数的 100%）。
