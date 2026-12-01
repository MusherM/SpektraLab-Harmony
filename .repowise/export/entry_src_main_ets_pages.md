# 应用页面与批处理交互

# 应用页面与批处理交互

照片编辑界面提供批量选择、同步调整、裁剪和导出，也显示应用更新信息。

用户通过照片选择器加入照片，再在批处理界面选择当前照片或一组选中照片。界面接收照片状态和缩略图，通过回调把选择、同步、移除和导出操作交给编辑界面。更新组件在界面出现时启动自动检查，并管理更新提示和发行说明对话框。

**批处理照片移除后的调用顺序**

```mermaid
sequenceDiagram
    participant Editor as 编辑界面
    participant Geometry as 照片几何规则
    Editor->>Editor: 移除批处理照片
    Editor->>Editor: 加载当前照片
    Editor->>Editor: 恢复缓存照片
    Editor->>Editor: 处理照片
    Editor->>Editor: 更新当前效果缩略图
    Editor->>Editor: 检查几何调整
    Editor->>Geometry: 检查裁剪
```

## 选择照片并浏览批处理

照片选择器限制可选数量，并根据数量切换单选或多选行为；确认操作返回所选照片的 URI。批处理胶片条是横向的照片列表，当前照片变化时会滚动到对应位置。用户可以从胶片条打开印样总览，印样总览是按照片展示批次内容并支持多选的界面。它按照片 ID 保存选择，再根据当前照片列表计算选中项的索引，供同步、移除和导出回调使用。`entry/src/main/ets/pages/BatchContactSheet.ets:104-163`

| 入口 | 用户可发起的操作 |
| --- | --- |
| 照片选择器 | 导入或添加所选照片 `entry/src/main/ets/pages/FormatPhotoPicker.ets:16-75` |
| 批处理胶片条 | 选择照片、打开总览或添加照片 `entry/src/main/ets/pages/BatchFilmstrip.ets:84-143` |
| 印样总览 | 选择照片，发起同步、移除或导出 `entry/src/main/ets/pages/BatchContactSheet.ets:104-163` |

来源：`FormatPhotoPicker.ets`, `BatchFilmstrip.ets`, `BatchContactSheet.ets`

## 同步调整并设置取景

同步面板以当前照片为来源，向目标照片应用用户选定的调整；面板出现时从默认同步选项初始化选择。来源照片未选择胶片与相纸时，材料摘要提示同步会清除目标照片的材料，效果和曝光选项则不会按默认值启用。裁剪编辑器保存照片的旋转角度和裁剪区域，拖动时按显示尺寸换算位移，并限制裁剪区域留在画面内。裁剪比例同步为 `free` 时恢复完整画面并保留各张照片的旋转。`entry/src/main/ets/pages/BatchSyncSheet.ets:6-65`

来源：`BatchSyncSheet.ets`

## 生成边框预览并导出

边框卡片在显示时加载边框图层，并用当前照片、胶片名称和取景设置生成最长边为 256 的预览；卡片消失时释放缩略图。刷新期间若卡片已失效或照片不存在，生成过程提前返回；加载或合成失败时记录错误。边框合成遇到 `FILM_RAIL` 时使用胶片框绘制，其余带 ID 的边框缺少图层时抛出错误。批量导出弹窗展示待导出数量、进度与结果，并提示会跳过未选胶片的 RAW、未调整或无法读取的照片。`entry/src/main/ets/pages/BatchExportModal.ets:6-65`

来源：`FrameBorders.ets`, `BatchExportModal.ets`

## 检查更新并关闭提示

更新组件出现时启动自动检查，并通过独立对话框管理更新提示和发行说明。组件消失时停止当前检查，递增检查版本并清除检查中状态。若对话框仍然打开，组件会关闭它；关闭发行说明时还会将 `releaseNotesDialogOpen` 设为 `false`。`entry/src/main/ets/pages/AppUpdates.ets:317-376`

来源：`AppUpdates.ets`

## 安全修改

近 90 天的变更记录中，`Index.ets` 有 13 次提交，`Settings.ets` 有 5 次提交。修改批处理交互时，可以从 `Index.ets` 中检查操作如何与各个界面组件连接。`entry/src/main/ets/pages/Index.ets`

来源：`Index.ets`, `Settings.ets`

## 阅读顺序

- `Index.ets`：先了解编辑界面引用了哪些批处理组件。
- `BatchContactSheet.ets`：了解批次选择如何按照片 ID 保存并转换为索引。
- `BatchSyncSheet.ets`：了解同步面板的默认选择和来源照片状态。
- `FrameBorderCard.ets`：了解边框预览的刷新和资源释放。

## 模块连接

- 依赖：`entry/src/main/ets/common/`, 仓库根目录, `entry/src/main/cpp/types/libspektralab/`
