# 文件: entry/src/main/ets/common/MaterialNames.ets

# entry/src/main/ets/common/MaterialNames.ets

## 概览

`MaterialNames.ets` 定义了 `MaterialName`, `MaterialPair`, `materialPairFromFilename` 和 其余 2 项。 该文件 被 `entry/src/main/ets/pages/Index.ets` 和 `scripts/material-filenames.mjs` 导入。

该文件 属于 Utility 层，并被其他层导入。

## 公共 API

- `function materialPairFromFilename(filename: string) -> MaterialPair | undefined`
- `function exportTitle(filename: string, filmId: string, paperId: string) -> string`
- `interface MaterialName`
- `interface MaterialPair`
- `MATERIAL_NAMES: MaterialName[] = […]`

## 调用方

- `entry/src/main/ets/pages/Index.ets`
- `scripts/material-filenames.mjs`

## 变更历史

历史共有 2 次提交，近 90 天有 2 次。 最近一次提交于 2026-11-20。 **MusherM** 编写了当前 98% 的代码行（占提交数的 50%）。
