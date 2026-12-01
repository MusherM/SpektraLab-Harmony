# 文件: entry/src/main/ets/pages/Index.ets

# entry/src/main/ets/pages/Index.ets

## 概览

`Index.ets` 从本仓库导入了 29 个文件。 其中 17 个位于 `entry/src/main/ets/common`。 该文件 属于 Application 层，并被其他层导入。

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

## 依赖

- `entry/src/main/ets/common/EditorTheme.ets`, `entry/src/main/ets/common/PhotoGeometry.ets`, `entry/src/main/ets/common/MaterialNames.ets`, `entry/src/main/ets/common/BorderFraming.ets`, `entry/src/main/ets/common/MaterialOrder.ets`, `entry/src/main/ets/common/InteractionRules.ets`, `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/AppReviewService.ets`, `entry/src/main/ets/common/ExportFormat.ets`, `entry/src/main/ets/common/ExportQuality.ets`, `entry/src/main/ets/common/PhotoPixels.ets`, `entry/src/main/ets/common/RawOrientation.ets`, `entry/src/main/ets/common/ExportAttempt.ets`, `entry/src/main/ets/common/MaterialPagerRules.ets`, `entry/src/main/ets/common/BatchRules.ets`, `entry/src/main/ets/common/BatchCacheRules.ets`, `entry/src/main/ets/common/ToneAdjustments.ets`
- `entry/src/main/ets/pages/CropEditor.ets`, `entry/src/main/ets/pages/FormatPhotoPicker.ets`, `entry/src/main/ets/pages/HomeGallery.ets`, `entry/src/main/ets/pages/AppUpdates.ets`, `entry/src/main/ets/pages/FrameBorders.ets`, `entry/src/main/ets/pages/FrameBorderCard.ets`, `entry/src/main/ets/pages/MaterialPager.ets`, `entry/src/main/ets/pages/BatchFilmstrip.ets`

_以及另外 4 项。_

## 变更历史

历史共有 13 次提交，近 90 天有 13 次。 最近一次提交于 2026-11-25。 **Musher** 为主要维护者，占提交数的 92%。 该文件是本仓库的变更热点之一。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/common/ReleaseNotes.ets`: 共同提交 7 次 (最近一次共同修改于 2026-11-25)
- `native/editor_module.cpp`: 共同提交 6 次 (最近一次共同修改于 2026-11-25)
- `native/raw_decode.cpp`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/pages/Settings.ets`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)
