# 文件: entry/src/main/ets/common/MaterialOrder.ets

# entry/src/main/ets/common/MaterialOrder.ets

## 概览

`MaterialOrder.ets` 定义了 `materialOrder` 和 `moveVisibleMaterial`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 和 `scripts/test-material-order.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function moveVisibleMaterial(order: string[], visible: string[], from: number, to: number) -> string[]`
- `function materialOrder(defaultIds: string[], savedIds: string[]) -> string[]`

## 调用方

- `entry/src/main/ets/pages/Index.ets`
- `scripts/test-material-order.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-23。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
