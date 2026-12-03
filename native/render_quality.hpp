#pragma once
#include <cstddef>
#include <cstdint>

namespace harmony_perf {

struct RenderQuality {
    int mixture_scale = 1;       // 1 = exact full-res, 2 = Tier B half-res blur mixture
    bool iir_f32 = false;        // false = exact double-float IIR, true = float32 IIR (used with mixture_scale >= 2)
    uint32_t print_lut_size = 0; // 0 = exact spectral print+scan, 65 = dynamic GPU-baked 65^3 3D LUT
    bool transient_oneshot = false; // true = background one-shot preview; drop session caches as soon as consumed
};

struct Rgba8Upload {
    const uint8_t* pixels = nullptr;
    size_t pixel_count = 0;
};

struct Rgb16UUpload {
    const uint16_t* samples = nullptr;
    size_t sample_count = 0;
};

struct Rgba8Readback {
    uint8_t* owned_rgba8 = nullptr;
    uint32_t width = 0;
    uint32_t height = 0;
    bool completed = false;
};

const RenderQuality& current_render_quality();
void set_render_quality(const RenderQuality& quality);

const Rgba8Upload& current_rgba8_upload();
void set_rgba8_upload(const Rgba8Upload& upload);

const Rgb16UUpload& current_rgb16u_upload();
void set_rgb16u_upload(const Rgb16UUpload& upload);

Rgba8Readback* current_rgba8_readback();
void set_rgba8_readback(Rgba8Readback* readback);

inline RenderQuality exact_quality() { return {1, false, 0u, false}; }
inline RenderQuality fast_quality() { return {2, true, 65u, false}; }
inline RenderQuality fast_oneshot_quality() { return {2, true, 65u, true}; }

class ScopedRenderQuality {
public:
    explicit ScopedRenderQuality(const RenderQuality& next) : prev_(current_render_quality()) {
        set_render_quality(next);
    }
    ~ScopedRenderQuality() { set_render_quality(prev_); }
    ScopedRenderQuality(const ScopedRenderQuality&) = delete;
    ScopedRenderQuality& operator=(const ScopedRenderQuality&) = delete;

private:
    RenderQuality prev_;
};

class ScopedRgba8Upload {
public:
    ScopedRgba8Upload(const uint8_t* pixels, size_t pixel_count) : prev_(current_rgba8_upload()) {
        set_rgba8_upload({pixels, pixel_count});
    }
    ~ScopedRgba8Upload() { set_rgba8_upload(prev_); }
    ScopedRgba8Upload(const ScopedRgba8Upload&) = delete;
    ScopedRgba8Upload& operator=(const ScopedRgba8Upload&) = delete;

private:
    Rgba8Upload prev_;
};

class ScopedRgb16UUpload {
public:
    ScopedRgb16UUpload(const uint16_t* samples, size_t sample_count) : prev_(current_rgb16u_upload()) {
        set_rgb16u_upload({samples, sample_count});
    }
    ~ScopedRgb16UUpload() { set_rgb16u_upload(prev_); }
    ScopedRgb16UUpload(const ScopedRgb16UUpload&) = delete;
    ScopedRgb16UUpload& operator=(const ScopedRgb16UUpload&) = delete;

private:
    Rgb16UUpload prev_;
};

class ScopedRgba8Readback {
public:
    ScopedRgba8Readback(uint32_t width, uint32_t height)
        : state_{nullptr, width, height, false}, prev_(current_rgba8_readback()) {
        set_rgba8_readback(&state_);
    }
    ~ScopedRgba8Readback() { set_rgba8_readback(prev_); }
    bool completed() const { return state_.completed; }
    uint8_t* take_owned() {
        uint8_t* p = state_.owned_rgba8;
        state_.owned_rgba8 = nullptr;
        return p;
    }
    ScopedRgba8Readback(const ScopedRgba8Readback&) = delete;
    ScopedRgba8Readback& operator=(const ScopedRgba8Readback&) = delete;

private:
    Rgba8Readback state_;
    Rgba8Readback* prev_;
};

}  // namespace harmony_perf
