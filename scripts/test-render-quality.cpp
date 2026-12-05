#include "../native/render_quality.hpp"
#include <cassert>
#include <stdexcept>
#include <thread>

using namespace harmony_perf;

int main() {
    uint8_t jpeg[4]{};
    uint16_t raw[3]{};
    ScopedRenderQuality preview(fast_oneshot_quality());
    ScopedRgb16UUpload upload(raw, 3);
    ScopedRgba8Readback output(1, 1);
    std::thread exporter([&] {
        // A concurrent exact export must not inherit transient preview state or its buffers.
        assert(current_render_quality().mixture_scale == 1);
        assert(!current_render_quality().iir_f32 && !current_render_quality().print_lut_size);
        assert(!current_render_quality().transient_oneshot && !current_rgb16u_upload().samples);
        assert(!current_rgba8_readback());
        ScopedRgba8Upload source(jpeg, 1);
        assert(current_rgba8_upload().pixels == jpeg && current_rgba8_upload().pixel_count == 1);
    });
    exporter.join();
    auto *outer = current_rgba8_readback();
    try {
        ScopedRenderQuality exact(exact_quality());
        ScopedRgb16UUpload empty(nullptr, 0);
        ScopedRgba8Readback nested(2, 3);
        assert(current_rgba8_readback()->width == 2 && current_rgba8_readback()->height == 3);
        throw std::runtime_error("interrupted export");
    } catch (const std::runtime_error&) {}
    assert(current_rgb16u_upload().samples == raw && current_rgb16u_upload().sample_count == 3);
    assert(current_render_quality().mixture_scale == 2 && current_render_quality().iir_f32);
    assert(current_render_quality().transient_oneshot && current_render_quality().print_lut_size == 65);
    assert(current_rgba8_readback() == outer);
    outer->owned_rgba8 = jpeg;
    outer->completed = true;
    assert(output.completed() && output.take_owned() == jpeg && output.take_owned() == nullptr);
}
