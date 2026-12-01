# 文件: native/raw_decode.cpp

# native/raw_decode.cpp

## 概览

`raw_decode.cpp` 定义了 `decode`, `decode`, `decode_buffer` 和 其余 2 项。 该文件 被 `native/raw_decode.hpp` 导入。

该文件 导入了 `native/raw_decode.hpp`。 该文件 属于 Application 层。

## 公共 API

- `DecodeWorker`
  - `run_path(const std::string& path, const DecodeOptions& options) -> DecodeResult`
  - `run_buffer(const uint8_t* data, size_t size, const DecodeOptions& options) -> DecodeResult`
  - `def DecodeWorker()`
  - `def ~DecodeWorker()`
- `decode(const std::string& path, std::string* warning) -> spk::io::DecodedRaw`
- `decode_buffer(…) -> spk::io::DecodedRaw`
- `decode(const std::string& path, const DecodeOptions& options, std::string* warning) -> spk::io::DecodedRaw`
- `harmony_raw`
- `ObservingLibRaw`
  - `def ObservingLibRaw()`
- `decode_buffer(const uint8_t* data, size_t size, std::string* warning) -> spk::io::DecodedRaw`

## 调用方

- `native/raw_decode.hpp`

## 依赖

- `native/raw_decode.hpp`

## 变更历史

历史共有 4 次提交，近 90 天有 4 次。 最近一次提交于 2026-11-25。 **Musher** 编写了当前 93% 的代码行（占提交数的 75%）。 该文件是本仓库的变更热点之一。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/pages/Index.ets`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)
- `native/editor_module.cpp`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)
- `native/raw_display.hpp`: 共同提交 3 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/cpp/types/libspektralab/index.d.ts`: 共同提交 2 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 2 次 (最近一次共同修改于 2026-11-25)
