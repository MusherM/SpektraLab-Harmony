# 文件: entry/src/main/ets/common/UpdateRules.ets

# entry/src/main/ets/common/UpdateRules.ets

## 概览

`UpdateRules.ets` 定义了 `automaticUpdateAllowed` 和 `UPDATE_SNOOZE_MS`。 该文件 被 `entry/src/main/ets/common/AppUpdateService.ets` 和 `scripts/test-update-rules.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function automaticUpdateAllowed(deferredUntil: number, now: number) -> boolean`
- `UPDATE_SNOOZE_MS: number = 7 * 24 * 60 * 60 * 1000`

## 调用方

- `entry/src/main/ets/common/AppUpdateService.ets`
- `scripts/test-update-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-18。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
