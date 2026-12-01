# 文件: entry/src/main/ets/pages/HomeGallery.ets

# entry/src/main/ets/pages/HomeGallery.ets

## 概览

`HomeGallery.ets` 定义了 `HomeRecipe`, `HomeGallery` 和 `HOME_RECIPES`。 该文件 被 `entry/src/main/ets/pages/Index.ets` 导入。

该文件 导入了 `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/HomeGalleryRules.ets` 和 `entry/src/main/ets/common/SelectionHaptics.ets`。 该文件 属于 Application 层。

## 公共 API

- `class HomeGallery`
  - `onSelect()`
  - `materialImage(id: string)`
  - `materialText(name: string, history: string)`
  - `recipeContent(recipe: HomeRecipe)`
  - `recipeCard(recipe: HomeRecipe, index: number)`
  - `aboutToAppear() -> void`
  - `aboutToDisappear() -> void`
  - `build()`
- `interface HomeRecipe`
- `HOME_RECIPES: HomeRecipe[] = [{…}]`

## 调用方

- `entry/src/main/ets/pages/Index.ets`

## 依赖

- `entry/src/main/ets/common/SelectionHaptics.ets`, `entry/src/main/ets/common/AppLog.ets`, `entry/src/main/ets/common/HomeGalleryRules.ets`

## 变更历史

历史共有 3 次提交，近 90 天有 3 次。 最近一次提交于 2026-11-24。 **MusherM** 编写了当前 62% 的代码行（占提交数的 33%）。 该文件是本仓库的变更热点之一。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/cpp/types/libspektralab/index.d.ts`: 共同提交 2 次 (最近一次共同修改于 2026-11-24)
- `entry/src/main/ets/pages/Feedback.ets`: 共同提交 2 次 (最近一次共同修改于 2026-11-24)
- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 2 次 (最近一次共同修改于 2026-11-24)
- `native/editor_module.cpp`: 共同提交 2 次 (最近一次共同修改于 2026-11-24)
- `entry/src/main/ets/pages/FormatPhotoPicker.ets`: 共同提交 2 次 (最近一次共同修改于 2026-11-24)
