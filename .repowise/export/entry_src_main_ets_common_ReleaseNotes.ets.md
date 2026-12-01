# 文件: entry/src/main/ets/common/ReleaseNotes.ets

# entry/src/main/ets/common/ReleaseNotes.ets

## 概览

`ReleaseNotes.ets` 定义了 `ReleaseNoteSection`, `ReleaseNoteVersionTab`, `ReleaseNotesDocument` 和 其余 2 项。 该文件 被 `entry/src/main/ets/pages/AppUpdates.ets`, `scripts/test-release-notes-rules.mjs` 和 `scripts/test-update-rules.mjs` 导入。

该文件 属于 照片编辑工具 层，并被其他层导入。

## 公共 API

- `function hasReleaseNotesContent(doc: ReleaseNotesDocument = RELEASE_NOTES_DOC) -> boolean`
- `interface ReleaseNoteSection`
- `interface ReleaseNoteVersionTab`
- `interface ReleaseNotesDocument`
- `RELEASE_NOTES_DOC: ReleaseNotesDocument = {…}`

## 调用方

- `scripts/test-release-notes-rules.mjs`, `scripts/test-update-rules.mjs`
- `entry/src/main/ets/pages/AppUpdates.ets`

## 变更历史

历史共有 10 次提交，近 90 天有 10 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。 该文件是本仓库的变更热点之一。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/pages/Index.ets`: 共同提交 9 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/common/RawOrientation.ets`: 共同提交 3 次 (最近一次共同修改于 2026-11-23)
- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 4 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/pages/Settings.ets`: 共同提交 3 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/common/AppUpdateService.ets`: 共同提交 2 次 (最近一次共同修改于 2026-12-01)
