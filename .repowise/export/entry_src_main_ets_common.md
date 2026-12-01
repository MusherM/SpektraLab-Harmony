# 通用服务与处理规则

# 通用服务与处理规则

照片处理规则管理批量照片、裁切和边框取景，并提供日志、应用评价与更新服务。

调用方传入照片状态、处理参数或应用运行信息，取得处理结果、缓存就绪状态或服务操作结果。部分服务还会保存进度和设置，供后续调用使用。

**组件之间的数据关系**

```mermaid
flowchart LR
  Pixels["照片像素<br/><small>common/PhotoPixels.ets</small>"]
  Raw["原始照片方向<br/><small>common/RawOrientation.ets</small>"]
  Geometry["照片几何<br/><small>common/PhotoGeometry.ets</small>"]
  Border["边框取景<br/><small>common/BorderFraming.ets</small>"]
  Batch["批处理规则<br/><small>common/BatchRules.ets</small>"]
  Cache["批处理缓存规则<br/><small>common/BatchCacheRules.ets</small>"]
  Log["应用日志<br/><small>common/AppLog.ets</small>"]
  Review["应用评价<br/><small>common/AppReviewService.ets</small>"]
  Update["应用更新<br/><small>common/AppUpdateService.ets</small>"]
  Pixels -->|straightPhotoPixels| Geometry
  Raw -->|orientedPixelMap| Geometry
  Geometry -->|PhotoGeometry| Border
  Geometry -->|PhotoGeometry| Batch
  Geometry -->|PhotoGeometry| Cache
  Border -->|BorderFraming| Batch
  Border -->|BorderFraming| Cache
  Batch -->|BatchPhotoState| Cache
  Log -->|AppLog| Review
  Log -->|AppLog| Update
```

## 建立批量照片状态

批处理用 `BatchPhotoState` 保存单张照片的材料、几何信息和处理状态。创建时，只有同时提供胶卷和相纸才会应用配方，并将照片标记为已修改；否则两项材料均为空。照片尺寸和原始旋转角度从零开始，边框取景记录使用空映射，导出与加载失败标记均为假。`hasBatchMaterials` 只有在胶卷和相纸都非空时才返回真。`entry/src/main/ets/common/BatchRules.ets:125-157`

来源：`BatchRules.ets`

## 计算裁切和边框取景

照片几何信息以角度、比例和四条归一化边界描述取景区域。选择已有比例或自由比例时，`selectRatio` 保留边界；选择其他比例时，它根据当前面积调整矩形，并将矩形限制在照片内。边框取景规则可以在给定区域内居中取景，也可以围绕中心缩放并限制尺寸；窗口画幅改变时，`framingForWindow` 按新画幅计算区域。`entry/src/main/ets/common/BorderFraming.ets:16-28`

生成像素图时，`geometryMap` 先组合原始方向和几何角度，再在需要时裁切；处理失败会释放像素图并抛出错误。将边框取景换算回原图坐标时，`framingInSource` 分别处理 90°、180° 和 270° 旋转。`entry/src/main/ets/common/PhotoGeometry.ets:92-107`

来源：`PhotoGeometry.ets`, `BorderFraming.ets`

## 判断批处理缓存是否可用

缓存键用于比较已有处理结果与当前照片设置。完整且未旋转的照片使用 `full` 几何键；其他几何键包含角度、比例和保留六位小数的边界。渲染键包含胶卷、相纸和四个处理值，缺少任一材料时为空。`entry/src/main/ets/common/BatchCacheRules.ets:57-71`

就绪检查接收照片状态、缓存快照和预期键，并分别返回解码、几何、预览、色调及边框结果的状态。没有快照时，这些状态全部为假；有待处理裁切时，几何、色调和边框结果均不能就绪。非完整照片还要匹配相应的裁切结果键，才能判定几何或色调结果就绪。`entry/src/main/ets/common/BatchCacheRules.ets:122-159`

来源：`BatchCacheRules.ets`

## 记录运行信息并管理评价与更新

`AppLog` 将事件写入控制台和日志文件，当前文件达到 64 KiB 时先将其重命名为上一份日志。生成日志快照时，它合并上一份和当前日志，清理缓存目录中符合命名规则且超过七天的旧文件，再写出快照并返回文件 URI。`entry/src/main/ets/common/AppLog.ets:9-54`

评价服务在导出后保存进度；满足导出次数、跨天、版本和冷却条件后，才请求评价对话框。它在请求前保存本次尝试时间和版本，若返回的错误码表示已经评价，则保存已评价状态。更新服务将自动更新的延后时间保存在设置中，也记录用户已查看的更新日志版本；更新日志有内容且当前版本高于已查看版本时，才满足自动展示条件。`entry/src/main/ets/common/AppReviewService.ets:10-60`

来源：`AppLog.ets`, `AppReviewService.ets`

## 安全修改

最近 90 天内，`ReleaseNotes.ets` 的提交次数最多，为 8 次；`RawOrientation.ets` 为 3 次，`BorderFraming.ets` 为 2 次。修改取景规则时，可先结合照片几何和缓存键检查裁切区域如何参与后续就绪判断。`entry/src/main/ets/common/BatchCacheRules.ets:122-159`

来源：`ReleaseNotes.ets`, `RawOrientation.ets`, `BorderFraming.ets`

## 从哪里开始阅读

- `BatchRules.ets`：先了解单张照片在批处理中的初始状态。
- `PhotoGeometry.ets`：再了解照片角度和裁切区域如何影响像素图。
- `BorderFraming.ets`：查看边框画幅如何决定取景区域。
- `BatchCacheRules.ets`：最后查看处理参数如何参与缓存就绪判断。

## 模块连接

- 调用方：`entry/src/main/ets/pages/`, `scripts/`, `entry/src/main/ets/entryability/`
- 依赖：仓库根目录
