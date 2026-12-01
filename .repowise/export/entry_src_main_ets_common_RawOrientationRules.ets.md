# 文件: entry/src/main/ets/common/RawOrientationRules.ets

# entry/src/main/ets/common/RawOrientationRules.ets

## 概览

`RawOrientationRules.ets` 定义了 `huaweiPreview`, `inferHuaweiRotation` 和 `SAMPLE_SIDE`。 该文件 被 `entry/src/main/ets/common/RawOrientation.ets` 和 `scripts/test-raw-orientation-rules.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function huaweiPreview(read, width, height) -> ArrayBuffer | undefined`
- `function inferHuaweiRotation(preview: Uint8Array, raw: Uint8Array, width: number, height: number) -> number`
- `SAMPLE_SIDE = 32`

## 调用方

- `entry/src/main/ets/common/RawOrientation.ets`
- `scripts/test-raw-orientation-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-23。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
