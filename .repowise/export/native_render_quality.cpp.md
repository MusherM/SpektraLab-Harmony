# 文件: native/render_quality.cpp

# native/render_quality.cpp

## 概览

`render_quality.cpp` 定义了 `current_render_quality`, `set_render_quality`, `current_rgba8_upload` 和 其余 6 项。 该文件 被 `native/render_quality.hpp` 导入。

该文件 导入了 `native/render_quality.hpp`。 该文件 属于 版本发布资料 层。

## 公共 API

- `set_render_quality(const RenderQuality& quality) -> void`
- `set_rgba8_upload(const Rgba8Upload& upload) -> void`
- `set_rgb16u_upload(const Rgb16UUpload& upload) -> void`
- `set_rgba8_readback(Rgba8Readback* readback) -> void`
- `current_render_quality() -> RenderQuality`
- `current_rgba8_upload() -> Rgba8Upload`
- `current_rgb16u_upload() -> Rgb16UUpload`
- `current_rgba8_readback() -> Rgba8Readback`
- `harmony_perf`

## 调用方

- `native/render_quality.hpp`

## 依赖

- `native/render_quality.hpp`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-25。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
