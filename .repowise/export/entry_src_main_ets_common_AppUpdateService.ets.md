# 文件: entry/src/main/ets/common/AppUpdateService.ets

# entry/src/main/ets/common/AppUpdateService.ets

## 概览

`AppUpdateService.ets` 定义了 `AppUpdateService`。 该文件 被 `entry/src/main/ets/pages/AppUpdates.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/ReleaseNotesRules.ets` 和 `entry/src/main/ets/common/UpdateRules.ets`。 该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `class AppUpdateService`
  - `markReleaseNotesSeen(context: common.UIAbilityContext, versionCode?: number) -> boolean`
  - `versionCode() -> number`
  - `automaticAllowed(context: common.UIAbilityContext) -> boolean`
  - `defer(context: common.UIAbilityContext) -> void`
  - `seenReleaseNotesVersionCode(context: common.UIAbilityContext) -> number`
  - `shouldAutoShowReleaseNotes(context: common.UIAbilityContext, hasContent: boolean) -> boolean`
  - `hasUpdate(context: common.UIAbilityContext) -> Promise<boolean>`
  - `bundleName() -> string`
  - `versionName() -> string`

## 调用方

- `entry/src/main/ets/pages/AppUpdates.ets`

## 依赖

- `entry/src/main/ets/common/UpdateRules.ets`, `entry/src/main/ets/common/ReleaseNotesRules.ets`, `entry/src/main/ets/common/AppLog.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-18。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
