#include "render_quality.hpp"

namespace harmony_perf {
namespace {
thread_local RenderQuality g_quality{};
thread_local Rgba8Upload g_rgba8_upload{};
thread_local Rgb16UUpload g_rgb16u_upload{};
thread_local Rgba8Readback* g_rgba8_readback = nullptr;
}  // namespace

const RenderQuality& current_render_quality() { return g_quality; }

void set_render_quality(const RenderQuality& quality) { g_quality = quality; }

const Rgba8Upload& current_rgba8_upload() { return g_rgba8_upload; }

void set_rgba8_upload(const Rgba8Upload& upload) { g_rgba8_upload = upload; }

const Rgb16UUpload& current_rgb16u_upload() { return g_rgb16u_upload; }

void set_rgb16u_upload(const Rgb16UUpload& upload) { g_rgb16u_upload = upload; }

Rgba8Readback* current_rgba8_readback() { return g_rgba8_readback; }

void set_rgba8_readback(Rgba8Readback* readback) { g_rgba8_readback = readback; }

}  // namespace harmony_perf
