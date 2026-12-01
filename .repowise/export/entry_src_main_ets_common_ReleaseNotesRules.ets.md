# 文件: entry/src/main/ets/common/ReleaseNotesRules.ets

# entry/src/main/ets/common/ReleaseNotesRules.ets

## 概览

`ReleaseNotesRules.ets` 定义了 `ReleaseNotesLayout`, `StartupUpdateAction`, `normalizeSeenVersionCode` 和 其余 6 项。 该文件 被 `entry/src/main/ets/common/AppUpdateService.ets`, `entry/src/main/ets/pages/AppUpdates.ets` 和 `scripts/test-release-notes-rules.mjs` 导入。

该文件 属于 照片编辑通用逻辑 层，并被其他层导入。

## 公共 API

- `function normalizeSeenVersionCode(seenVersionCode: number) -> number`
- `function computeReleaseNotesLayout(…) -> ReleaseNotesLayout`
- `function normalizeCurrentVersionCode(currentVersionCode: number) -> number`
- `function shouldAutoShowReleaseNotes(currentVersionCode: number, seenVersionCode: number, hasContent: boolean) -> boolean`
- `function nextSeenVersionCode(currentVersionCode: number, seenVersionCode: number) -> number`
- `function resolveStartupUpdateAction(…) -> StartupUpdateAction`
- `function canOpenUpdatePrompt(manual: boolean, releaseNotesOpen: boolean, updatePromptOpen: boolean) -> boolean`
- `interface ReleaseNotesLayout`
- `type StartupUpdateAction`

## 调用方

- `entry/src/main/ets/common/AppUpdateService.ets`
- `entry/src/main/ets/pages/AppUpdates.ets`
- `scripts/test-release-notes-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
