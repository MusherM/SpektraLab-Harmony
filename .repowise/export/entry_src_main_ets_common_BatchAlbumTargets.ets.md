# 文件: entry/src/main/ets/common/BatchAlbumTargets.ets

# entry/src/main/ets/common/BatchAlbumTargets.ets

## 概览

`BatchAlbumTargets.ets` 定义了 `PendingTarget` 和 `BatchAlbumTargets`。 该文件 被 `entry/src/main/ets/entryability/EntryAbility.ets`, `entry/src/main/ets/pages/Index.ets` 和 `scripts/test-batch-album-targets.mjs` 导入。

该文件 导入了 `entry/src/main/ets/common/AppLog.ets`。

## 公共 API

- `class BatchAlbumTargets`
  - `close(index: number) -> void`
  - `constructor(ctx: common.UIAbilityContext)`
  - `retainedStages() -> string[]`
  - `reserve(index, source, title, extension, library, recipe) -> Promise<void>`
  - `has(index: number) -> boolean`
  - `write(index: number, temp: string) -> Promise<PendingTarget>`
  - `finish(keys: string[]) -> void`
  - `closeAll() -> void`
- `interface PendingTarget`

## 调用方

- `entry/src/main/ets/entryability/EntryAbility.ets`
- `entry/src/main/ets/pages/Index.ets`
- `scripts/test-batch-album-targets.mjs`

## 依赖

- `entry/src/main/ets/common/AppLog.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-03。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
