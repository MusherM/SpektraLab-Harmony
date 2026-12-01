# 原生接口类型声明

# 原生接口类型声明

原生接口类型声明让页面代码能够使用原生引擎的类型。

页面代码导入 `RawFrame` 和 `nativeEngine`。渲染接口声明接收资源、像素数据和渲染参数，并返回 `ArrayBuffer`。`entry/src/main/cpp/types/libspektralab/index.d.ts:1-2`

## 从页面使用声明

`entry/src/main/ets/pages/` 导入 `RawFrame` 和 `nativeEngine`。`RawFrame` 是页面代码使用的原生帧类型名称，`nativeEngine` 是页面代码导入的原生引擎名称。修改页面与原生引擎之间使用的类型时，可以先从这些导入名称定位调用方。`entry/src/main/ets/pages/`

来源：`index.d.ts`

## 声明渲染所需的数据

`render` 的声明列出渲染调用所需的数据，并将返回类型标为 `ArrayBuffer`。其中 `pixels` 使用 `ArrayBuffer`，`width` 和 `height` 使用数字，`resources` 和 `params` 使用字符串。声明还包含三个可选参数：`operation`、`fastMode` 和 `preservePreviewCache`。`entry/src/main/cpp/types/libspektralab/index.d.ts:1-2`

来源：`index.d.ts`

## 声明操作标识

操作标识是声明中用于区分一次操作的数字。`beginOperation` 返回一个数字；`cancelOperation` 和 `endOperation` 分别接收一个操作标识，返回类型均为 `void`。`render` 也接受可选的 `operation` 参数。`entry/src/main/cpp/types/libspektralab/index.d.ts:10-12`

来源：`index.d.ts`

## 安全修改

`index.d.ts` 在所记录的最近 90 天内涉及 3 次提交。修改声明时，可以结合提交历史检查相关变化。`entry/src/main/cpp/types/libspektralab/index.d.ts`

来源：`index.d.ts`

## 从哪里开始阅读

- `index.d.ts`：先查看原生引擎的类型声明和渲染调用形式。
- `entry/src/main/ets/pages/Index.ets`：再查看页面如何导入这些声明。

## 模块连接

- 调用方：`entry/src/main/ets/pages/`
