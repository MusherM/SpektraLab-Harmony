# 文件: entry/src/main/ets/common/ToneAdjustments.ets

# entry/src/main/ets/common/ToneAdjustments.ets

## 概览

`ToneAdjustments.ets` 定义了 `normalizeToneValue`, `normalizeToneValues`, `hasToneAdjustments` 和 其余 11 项。 该文件 被 5 个文件导入。

该文件 属于 照片编辑通用逻辑 层，并被其他层导入。

## 公共 API

- `function normalizeToneValue(value: number) -> number`
- `function hasToneAdjustments(tone: number[]) -> boolean`
- `function toneCacheKey(tone: number[]) -> string`
- `function applyToneToRgbaBuffer(buffer, temperature, contrast, saturation) -> boolean`
- `function formatToneValue(value: number) -> string`
- `function buildToneColorMatrix(temperature, contrast, saturation, offsetScale) -> number[]`
- `function normalizeToneValues(values?: number[]) -> number[]`
- `function toneValuesEqual(a: number[], b: number[]) -> boolean`
- `TONE_MIN: number = -100`
- `TONE_MAX: number = 100`
- `TONE_TEMPERATURE: number = 0`
- `TONE_CONTRAST: number = 1`
- `TONE_SATURATION: number = 2`
- `DEFAULT_TONE_VALUES: number[] = [0, 0, 0]`

## 调用方

- `entry/src/main/ets/pages/BatchSyncSheet.ets`, `entry/src/main/ets/pages/Index.ets`
- `scripts/test-batch-rules.mjs`, `scripts/test-tone-adjustments.mjs`
- `entry/src/main/ets/common/BatchRules.ets`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
