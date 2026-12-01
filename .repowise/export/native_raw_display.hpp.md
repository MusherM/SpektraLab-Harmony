# 文件: native/raw_display.hpp

# native/raw_display.hpp

## 概览

`raw_display.hpp` 定义了 `display_linear`, `display_gain`, `display_pixel` 和 `harmony_raw`。 该文件 被 `native/editor_module.cpp` 和 `scripts/test-raw-display.cpp` 导入。

该文件 属于 Application 层，并被其他层导入。

## 公共 API

- `display_linear(const float* rgb) -> std::array<double, 3>`
- `display_gain(const std::vector<float>& rgb) -> double`
- `display_pixel(const float* rgb, uint8_t* rgba, double gain = 1.0) -> void`
- `harmony_raw`

## 调用方

- `native/editor_module.cpp`
- `scripts/test-raw-display.cpp`

## 变更历史

历史共有 3 次提交，近 90 天有 3 次。 最近一次提交于 2026-11-25。 **Musher** 编写了当前 83% 的代码行（占提交数的 67%）。 该文件是本仓库的变更热点之一。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `native/raw_decode.cpp`: 共同提交 3 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/pages/Index.ets`: 共同提交 3 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/cpp/types/libspektralab/index.d.ts`: 共同提交 2 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/pages/Settings.ets`: 共同提交 2 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 2 次 (最近一次共同修改于 2026-11-25)
