# 文件: entry/src/main/ets/entryability/EntryAbility.ets

# entry/src/main/ets/entryability/EntryAbility.ets

## 概览

`EntryAbility.ets` 定义了 `EntryAbility`。

该文件 导入了 `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/CreditsRules.ets` 和 `entry/src/main/ets/common/ExportQuality.ets`。 该文件 属于 版本发布资料 层，并被其他层导入。 该文件 是一个入口点。

## 公共 API

- `class EntryAbility`
  - `onForeground() -> void`
  - `onBackground() -> void`
  - `onCreate(want: Want) -> void`
  - `onWindowStageCreate(stage: window.WindowStage) -> Promise<void>`
  - `onWindowStageDestroy() -> void`

## 依赖

- `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/CreditsRules.ets`, `entry/src/main/ets/common/ExportQuality.ets`

## 变更历史

历史共有 5 次提交，近 90 天有 5 次。 最近一次提交于 2026-12-01。 **MusherM** 编写了当前 56% 的代码行（占提交数的 20%）。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/pages/Index.ets`: 共同提交 5 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/pages/Settings.ets`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/common/ReleaseNotes.ets`: 共同提交 4 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/pages/AppUpdates.ets`: 共同提交 3 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/cpp/types/libspektralab/index.d.ts`: 共同提交 4 次 (最近一次共同修改于 2026-12-01)
