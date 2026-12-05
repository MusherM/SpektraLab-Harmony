# 文件: native/raw_decode.hpp

# native/raw_decode.hpp

## 概览

`raw_decode.hpp` 定义了 `DecodeOptions`, `decode`, `decode` 和 其余 4 项。 该文件 被 `native/editor_module.cpp`, `native/raw_decode.cpp` 和 `scripts/test-raw-worker.cpp` 导入。

该文件 导入了 `native/raw_decode.cpp`。 该文件 属于 版本发布资料 层，并被其他层导入。

## 公共 API

- `struct DecodeOptions`
- `harmony_raw`
- `decode(const std::string& path, std::string* warning = nullptr)`
- `decode(const std::string& path, const DecodeOptions& options, std::string* warning = nullptr)`
- `decode_fd(int fd, uint64_t file_size, const DecodeOptions& options, std::string* warning = nullptr)`
- `decode_buffer(const uint8_t* data, size_t size, std::string* warning = nullptr)`
- `decode_buffer(const uint8_t* data, size_t size, const DecodeOptions& options, std::string* warning = nullptr)`

## 调用方

- `native/editor_module.cpp`, `native/raw_decode.cpp`
- `scripts/test-raw-worker.cpp`

## 依赖

- `native/raw_decode.cpp`

## 变更历史

历史共有 3 次提交，近 90 天有 3 次。 最近一次提交于 2026-12-03。 **Musher** 编写了当前 73% 的代码行（占提交数的 67%）。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 3 次 (最近一次共同修改于 2026-12-03)
- `entry/src/main/ets/pages/Index.ets`: 共同提交 3 次 (最近一次共同修改于 2026-12-03)
- `entry/src/main/ets/pages/Settings.ets`: 共同提交 3 次 (最近一次共同修改于 2026-12-03)
- `entry/src/main/cpp/types/libspektralab/index.d.ts`: 共同提交 3 次 (最近一次共同修改于 2026-12-03)
- `native/render_quality.cpp`: 共同提交 2 次 (最近一次共同修改于 2026-12-03)
