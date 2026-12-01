# 文件: entry/src/main/ets/common/SelectionHaptics.ets

# entry/src/main/ets/common/SelectionHaptics.ets

## 概览

`SelectionHaptics.ets` 定义了 `SelectionHaptics`。 该文件 被 `entry/src/main/ets/pages/HomeGallery.ets` 和 `entry/src/main/ets/pages/MaterialPager.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/AppLog.ets`。 该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `class SelectionHaptics`
  - `prepare(surface: string) -> void`
  - `pulse(surface: string, index: number, source: string) -> Promise<void>`

## 调用方

- `entry/src/main/ets/pages/HomeGallery.ets`, `entry/src/main/ets/pages/MaterialPager.ets`

## 依赖

- `entry/src/main/ets/common/AppLog.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-24。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
