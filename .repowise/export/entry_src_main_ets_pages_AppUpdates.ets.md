# 文件: entry/src/main/ets/pages/AppUpdates.ets

# entry/src/main/ets/pages/AppUpdates.ets

## 概览

`AppUpdates.ets` 定义了 `AppUpdates`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 和 `entry/src/main/ets/pages/Settings.ets` 导入。

该文件 从本仓库导入了 4 个文件。 全部位于 `entry/src/main/ets/common`。 该文件 属于 Application 层。

## 公共 API

- `UpdatePrompt`
  - `onLater()`
  - `onStore()`
  - `onDismiss()`
  - `build()`
- `ReleaseNotesDialog`
  - `onDismiss()`
  - `mediaCard(media: Resource, ratio: number, caption: string, alt: string | undefined, compact: boolean)`
  - `sectionItem(section: ReleaseNoteSection, index: number, total: number, compact: boolean)`
  - `build()`
- `class AppUpdates`
  - `aboutToAppear() -> void`
  - `aboutToDisappear() -> void`
  - `build()`

## 调用方

- `entry/src/main/ets/pages/Index.ets`, `entry/src/main/ets/pages/Settings.ets`

## 依赖

- `entry/src/main/ets/common/AppUpdateService.ets`, `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/ReleaseNotes.ets`, `entry/src/main/ets/common/ReleaseNotesRules.ets`

## 变更历史

历史共有 3 次提交，近 90 天有 3 次。 最近一次提交于 2026-11-24。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。 该文件是本仓库的变更热点之一。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 2 次 (最近一次共同修改于 2026-11-24)
