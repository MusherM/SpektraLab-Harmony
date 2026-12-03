# 文件: entry/src/main/ets/pages/Index.ets

# entry/src/main/ets/pages/Index.ets

## 概览

`Index.ets` 被 `scripts/test-credits-rules.mjs` 导入。

该文件 从本仓库导入了 30 个文件。 其中 18 个位于 `entry/src/main/ets/common`。 该文件 属于 版本发布与应用 层，并被其他层导入。

## 公共 API

- `Index`
  - `cover(stock: Stock, fit: ImageFit = ImageFit.Cover)`
  - `materials(full: boolean)`
  - `action(label: string, fn: () => void, accent: boolean = false)`
  - `materialRow(stock: Stock, linked: boolean)`
  - `adjustments()`
  - `borderPicker(forceGrid: boolean)`
  - `materialPager(height: number)`
  - `materialFan()`
  - `materialTabs()`
  - `batchControlBar()`
  - `photo()`
  - `card(stock: Stock)`
  - `compactMaterials()`
  - `adjustmentSlider(index: number)`
  - `toneSlider(toneIndex: number)`
  - `filmAdjustmentRow(index: number)`
  - `toneAdjustmentRow(toneIndex: number)`
  - `borderCard(border: FrameBorder, grid: boolean)`
  - `borderList(grid: boolean)`
  - `borderName()`
  - `fanCard(option: MaterialPage)`
  - `bottomPanel()`
  - `sidePanel()`
  - `aboutToAppear() -> void`
  - `onPageShow() -> void`
  - `onPageHide() -> void`
  - `aboutToDisappear() -> void`
  - `onBackPress() -> boolean`
  - `importMenu()`
  - `build()`
- `DevelopingFilm`
  - `onSaveHelp()`
  - `saveHelp()`
  - `aperture()`
  - `aboutToAppear() -> void`
  - `aboutToDisappear() -> void`
  - `build()`
- `LeaveEditorDialog`
  - `keep()`
  - `discard()`
  - `build()`

## 调用方

- `scripts/test-credits-rules.mjs`

## 依赖

- `entry/src/main/ets/common/EditorTheme.ets`, `entry/src/main/ets/common/PhotoGeometry.ets`, `entry/src/main/ets/common/MaterialNames.ets`, `entry/src/main/ets/common/BorderFraming.ets`, `entry/src/main/ets/common/MaterialOrder.ets`, `entry/src/main/ets/common/InteractionRules.ets`, `entry/src/main/ets/common/CreditsRules.ets`, `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/AppReviewService.ets`, `entry/src/main/ets/common/ExportFormat.ets`, `entry/src/main/ets/common/ExportQuality.ets`, `entry/src/main/ets/common/PhotoPixels.ets`, `entry/src/main/ets/common/RawOrientation.ets`, `entry/src/main/ets/common/ExportAttempt.ets`, `entry/src/main/ets/common/MaterialPagerRules.ets`, `entry/src/main/ets/common/BatchRules.ets`, `entry/src/main/ets/common/BatchCacheRules.ets`, `entry/src/main/ets/common/ToneAdjustments.ets`
- `entry/src/main/ets/pages/CropEditor.ets`, `entry/src/main/ets/pages/FormatPhotoPicker.ets`, `entry/src/main/ets/pages/HomeGallery.ets`, `entry/src/main/ets/pages/AppUpdates.ets`, `entry/src/main/ets/pages/FrameBorders.ets`, `entry/src/main/ets/pages/FrameBorderCard.ets`, `entry/src/main/ets/pages/MaterialPager.ets`

_以及另外 5 项。_

## 变更历史

历史共有 15 次提交，近 90 天有 15 次。 最近一次提交于 2026-12-01。 **Musher** 为主要维护者，占提交数的 93%。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/common/ReleaseNotes.ets`: 共同提交 9 次 (最近一次共同修改于 2026-12-01)
- `native/editor_module.cpp`: 共同提交 7 次 (最近一次共同修改于 2026-12-01)
- `native/raw_decode.cpp`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 5 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/ets/pages/Settings.ets`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)

## 材料库初始化与打包

编辑器启动时读取 `stocks.json` 建立胶片和相纸列表，再按引擎版本戳准备沙箱资源。构建 entry HAP 前，Hvigor 的 `verifyMaterialResources` 任务检查原生库、版本戳、引擎清单中的每个文件，以及目录中每款材料对应的配置。新工作树先执行 `scripts/stage-app.sh` 准备这些资源，缺项时构建会指出文件并终止。

## 批量保存到相册

系统保存控件授权后，编辑器先为本批可导出的照片创建相册 URI、打开可写文件，再逐张冲印、编码、校验并写入。已打开的文件可跨越临时授权时限。未完成目标单独持久化，续写时优先复用。部分成功或主动停止后，在结果页再次保存只处理本批尚未完成的项。
