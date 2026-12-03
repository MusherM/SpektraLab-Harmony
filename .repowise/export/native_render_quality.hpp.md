# 文件: native/render_quality.hpp

# native/render_quality.hpp

## 概览

`render_quality.hpp` 定义了 `RenderQuality`, `Rgba8Upload`, `Rgb16UUpload` 和 其余 17 项。 该文件 被 `native/editor_module.cpp` 和 `native/render_quality.cpp` 导入。

该文件 导入了 `native/render_quality.cpp`。 该文件 属于 版本发布资料 层。

## 公共 API

- `exact_quality() -> RenderQuality`
- `fast_quality() -> RenderQuality`
- `class ScopedRgba8Readback`
  - `completed() -> bool`
  - `take_owned() -> uint8_t`
  - `def ScopedRgba8Readback(uint32_t width, uint32_t height)`
  - `def ~ScopedRgba8Readback()`
  - `def ScopedRgba8Readback(const ScopedRgba8Readback&)`
  - `operator=(const ScopedRgba8Readback&) -> ScopedRgba8Readback`
- `struct RenderQuality`
- `struct Rgba8Upload`
- `struct Rgb16UUpload`
- `fast_oneshot_quality() -> RenderQuality`
- `class ScopedRenderQuality`
  - `def ScopedRenderQuality(const RenderQuality& next)`
  - `def ~ScopedRenderQuality()`
  - `def ScopedRenderQuality(const ScopedRenderQuality&)`
  - `operator=(const ScopedRenderQuality&) -> ScopedRenderQuality`
- `class ScopedRgb16UUpload`
  - `def ScopedRgb16UUpload(const uint16_t* samples, size_t sample_count)`
  - `def ~ScopedRgb16UUpload()`
  - `def ScopedRgb16UUpload(const ScopedRgb16UUpload&)`
  - `operator=(const ScopedRgb16UUpload&) -> ScopedRgb16UUpload`
- `harmony_perf`
- `struct Rgba8Readback`
- `current_render_quality()`
- `set_render_quality(const RenderQuality& quality)`
- `current_rgba8_upload()`
- `set_rgba8_upload(const Rgba8Upload& upload)`
- `current_rgb16u_upload()`
- `set_rgb16u_upload(const Rgb16UUpload& upload)`
- `current_rgba8_readback()`
- `set_rgba8_readback(Rgba8Readback* readback)`
- `class ScopedRgba8Upload`
  - `def ScopedRgba8Upload(const uint8_t* pixels, size_t pixel_count)`
  - `def ~ScopedRgba8Upload()`
  - `def ScopedRgba8Upload(const ScopedRgba8Upload&)`
  - `operator=(const ScopedRgba8Upload&) -> ScopedRgba8Upload`

## 调用方

- `native/editor_module.cpp`, `native/render_quality.cpp`

## 依赖

- `native/render_quality.cpp`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-25。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
