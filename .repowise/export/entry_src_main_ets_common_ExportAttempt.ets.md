# 文件: entry/src/main/ets/common/ExportAttempt.ets

# entry/src/main/ets/common/ExportAttempt.ets

## 概览

`ExportAttempt.ets` 定义了 `ExportAttempt` 和 `isGalleryPermissionError`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 和 `scripts/test-export-interruption.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function isGalleryPermissionError(code?: number | string, message?: string) -> boolean`
- `class ExportAttempt`
  - `requestConfirmation() -> boolean`
  - `resolveConfirmation(cancel: boolean) -> void`
  - `beginCommit() -> Promise<boolean>`

## 调用方

- `entry/src/main/ets/pages/Index.ets`
- `scripts/test-export-interruption.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-24。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
