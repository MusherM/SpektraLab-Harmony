# Entry

# Entry

Entry 提供照片编辑、批量调整和导出功能。

应用启动后进入编辑界面，用户可以选择照片并调整画面。页面使用通用处理规则和原生引擎类型，完成编辑与导出交互。

## 各部分如何配合

**启动入口加载编辑界面，页面再使用处理规则和原生接口类型。**

```mermaid
flowchart LR
    Common["通用服务与处理规则"]
    Pages["应用页面与批处理交互"]
    Src["src/"]
    Native["原生接口类型声明"]
    Hvigor["hvigorfile.ts"]

    Pages -->|"EDITOR_CORNER_RADIUS、AppLog、BATCH_MAX_PHOTOS、BatchPhotoState"| Common
    Src -->|"AppLog、normalizeExportQuality"| Common
    Pages -->|"RawFrame、nativeEngine"| Native
```

应用创建窗口时先启动日志，并把导出格式与质量写入共享状态。窗口准备过程结束时加载 `pages/Index`。编辑界面使用通用规则处理照片交互，并通过原生接口类型使用引擎。`src/main/ets/entryability/EntryAbility.ets:8-55`

来源：`src/main/ets/entryability/EntryAbility.ets`, `src/main/ets/pages/`

## 各部分负责什么

| 部分 | 负责内容 | 何时查看 |
| --- | --- | --- |
| **原生接口类型声明** | 为页面使用原生引擎提供类型。 | 修改页面与原生引擎之间的类型时，查看 `entry/src/main/cpp/types/libspektralab`。 |
| **通用服务与处理规则** | 管理批量照片、裁切和边框取景规则，并提供日志、应用评价和更新服务。 | 修改这些规则或服务时，查看 `entry/src/main/ets/common`。 |
| **应用页面与批处理交互** | 提供照片编辑、批量选择、同步调整、裁剪和导出界面，并显示更新信息。 | 修改用户操作或界面时，查看 `entry/src/main/ets/pages`。 |
| `src/main/ets/entryability/EntryAbility.ets` | 处理应用生命周期、启动设置和窗口初始化。 | 修改启动状态、窗口区域或首页加载时查看。 |
| `hvigorfile.ts` | 构建入口文件。 | 查看构建入口时打开。 |

## 启动时恢复导出设置

窗口创建时，`EntryAbility` 从 `settings` 读取导出设置，并写入 `AppStorage`。`AppStorage` 是应用共享状态的存储位置。格式只接受 `JPEG`、`PNG` 或 `HEIF`，其他值回退到 `JPEG`；质量经过 `normalizeExportQuality` 处理。读取设置发生异常时，格式设为 `JPEG`，质量设为 `HIGH`。`src/main/ets/entryability/EntryAbility.ets:8-55`

来源：`src/main/ets/entryability/EntryAbility.ets`

## 窗口和生命周期状态

应用进入前台或后台时，`EntryAbility` 更新 `appInForeground`。窗口初始化启用全屏，并把窗口尺寸和系统避让区域写入共享状态；避让区域或窗口尺寸变化时会重新计算这些值。窗口配置放在 `try` 中，`finally` 会加载 `pages/Index`。`src/main/ets/entryability/EntryAbility.ets:8-55`

来源：`src/main/ets/entryability/EntryAbility.ets`

## 调试预览状态

调试构建可以通过启动参数设置更新预览和发布说明预览状态。`updatePreview` 为 `available` 时，`updatePreviewAvailable` 设为真；`releaseNotesPreview` 为 `reset` 时，`releaseNotesPreviewReset` 设为真。这些状态只在 `BuildProfile.DEBUG` 条件内设置。`src/main/ets/entryability/EntryAbility.ets:8-55`

来源：`src/main/ets/entryability/EntryAbility.ets`

## 安全修改时先看哪里

近 90 天的变更集中在 `Index.ets` 和 `ReleaseNotes.ets`，两者分别有 13 次和 8 次提交。`Settings.ets` 有 5 次提交，`EntryAbility.ets` 有 4 次提交。修改启动逻辑时，应留意导出设置的回退值，以及窗口配置结束后加载首页的行为。`src/main/ets/entryability/EntryAbility.ets:8-55`

来源：`src/main/ets/pages/Index.ets`, `src/main/ets/common/ReleaseNotes.ets`, `src/main/ets/entryability/EntryAbility.ets`

## 从哪里开始阅读

- `src/main/ets/entryability/EntryAbility.ets`：先了解应用启动、共享状态和首页加载。
- `src/main/ets/pages/`：了解照片编辑界面与批处理交互。
- `src/main/ets/common/`：了解页面使用的处理规则和通用服务。
- `src/main/cpp/types/libspektralab/`：了解页面使用的原生引擎类型。

## 模块连接

- 调用方：`scripts/`
- 依赖：仓库根目录, `external:@ohos/`
