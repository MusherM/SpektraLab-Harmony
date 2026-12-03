# 文件: entry/src/main/cpp/types/libspektralab/index.d.ts

# entry/src/main/cpp/types/libspektralab/index.d.ts

## 概览

`index.d.ts` 定义了 `RawFrame`, `render`, `decodeRaw` 和 其余 7 项。 该文件 被 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 属于 原生接口声明 层，并被其他层导入。

## 公共 API

- `cancelOperation: (operation: number) => void`
- `beginOperation: () => number`
- `endOperation: (operation: number) => void`
- `render: (resources: string, pixels: ArrayBuffer, width: number, height: number, params: string,…)`
- `decodeRaw: (fd: number, cacheDir: string, operation?: number, needDisplay?: boolean, needLinear?: boolean) => RawFrame`
- `predecodeRaw: (fd: number, cacheDir: string, operation?: number, fastMode?: boolean) => boolean`
- `renderLinear: typeof render`
- `renderRaw: (resources: string, fd: number, params: string, cacheDir: string, operation?: number,…)`
- `clearResources: (releaseEngine: boolean) => void`
- `interface RawFrame`

## 调用方

- `entry/src/main/ets/pages/Index.ets`

## 变更历史

历史共有 4 次提交，近 90 天有 4 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 88% 的代码行（占提交数的 75%）。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 4 次 (最近一次共同修改于 2026-12-01)
- `native/editor_module.cpp`: 共同提交 4 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/pages/Settings.ets`: 共同提交 3 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/common/ReleaseNotes.ets`: 共同提交 3 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/pages/FormatPhotoPicker.ets`: 共同提交 3 次 (最近一次共同修改于 2026-12-01)
