# 文件: entry/src/main/ets/common/ExportQuality.ets

# entry/src/main/ets/common/ExportQuality.ets

## 概览

`ExportQuality.ets` 定义了 `ExportQuality`, `normalizeExportQuality`, `isFastExport` 和 其余 3 项。 该文件 被 5 个文件导入。 其中 3 个位于 `entry/src/main/ets/pages`。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function normalizeExportQuality(value: string) -> ExportQuality`
- `function isFastExport(quality: string) -> boolean`
- `function exportQualityLabel(quality: ExportQuality) -> string`
- `function exportQualityDescription(quality: string) -> string`
- `type ExportQuality`
- `EXPORT_QUALITY_OPTIONS: ExportQuality[] = ['HIGH', 'FAST']`

## 调用方

- `entry/src/main/ets/pages/BatchExportModal.ets`, `entry/src/main/ets/pages/Index.ets`, `entry/src/main/ets/pages/Settings.ets`
- `entry/src/main/ets/entryability/EntryAbility.ets`
- `scripts/test-export-quality.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-25。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
