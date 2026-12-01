# 文件: entry/src/main/ets/common/ReleaseNotesRules.ets

# entry/src/main/ets/common/ReleaseNotesRules.ets

## 概览

`ReleaseNotesRules.ets` 定义了 `ReleaseNotesLayout`, `StartupUpdateAction`, `normalizeSeenVersionCode` 和 其余 6 项。 该文件 被 `entry/src/main/ets/common/AppUpdateService.ets`, `entry/src/main/ets/pages/AppUpdates.ets` 和 `scripts/test-release-notes-rules.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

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
