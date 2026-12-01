# 文件: entry/src/main/ets/common/AppUpdateService.ets

# entry/src/main/ets/common/AppUpdateService.ets

## 概览

`AppUpdateService.ets` 定义了 `AppUpdateService`。 该文件 被 `entry/src/main/ets/pages/AppUpdates.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/ReleaseNotesRules.ets` 和 `entry/src/main/ets/common/UpdateRules.ets`。 该文件 属于 照片编辑通用逻辑 层，并被其他层导入。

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

历史共有 2 次提交，近 90 天有 2 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/common/ReleaseNotes.ets`: 共同提交 2 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 2 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/pages/Index.ets`: 共同提交 2 次 (最近一次共同修改于 2026-12-01)
- `scripts/test-update-rules.mjs`: 共同提交 2 次 (最近一次共同修改于 2026-12-01)
