# 文件: native/render_quality.hpp

# native/render_quality.hpp

## 概览

`render_quality.hpp` 定义了 `RenderQuality`, `ScopedRenderQuality`, `current_render_quality` 和 其余 4 项。 该文件 被 `native/editor_module.cpp` 和 `native/render_quality.cpp` 导入。

该文件 导入了 `native/render_quality.cpp`。 该文件 属于 Application 层。

## 公共 API

- `exact_quality() -> RenderQuality`
- `fast_quality() -> RenderQuality`
- `class ScopedRenderQuality`
  - `def ScopedRenderQuality(const RenderQuality& next)`
  - `def ~ScopedRenderQuality()`
  - `def ScopedRenderQuality(const ScopedRenderQuality&)`
  - `operator=(const ScopedRenderQuality&) -> ScopedRenderQuality`
- `struct RenderQuality`
- `harmony_perf`
- `current_render_quality()`
- `set_render_quality(const RenderQuality& quality)`

## 调用方

- `native/editor_module.cpp`, `native/render_quality.cpp`

## 依赖

- `native/render_quality.cpp`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-25。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
