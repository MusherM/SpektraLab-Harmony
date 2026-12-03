# 文件: native/editor_module.cpp

# native/editor_module.cpp

## 概览

`editor_module.cpp` 定义了 `trim_idle_memory` 和 `registerSpektraLab`。

该文件 导入了 `native/raw_decode.hpp`, `native/raw_display.hpp` 和 `native/render_quality.hpp`。 该文件 属于 版本发布资料 层，是该层的入口点。

## 公共 API

- `Cancelled`
  - `def Cancelled()`
- `trim_idle_memory(spk_engine* engine)`
- `RenderRegistration`
  - `def RenderRegistration(const std::shared_ptr<Operation>& operation, spk_session* session)`
  - `def ~RenderRegistration()`
- `PreviewSessionCache`
  - `reset() -> void`
- `Output`
  - `def ~Output()`
- `registerSpektraLab() -> void`

## 依赖

- `native/raw_decode.hpp`, `native/raw_display.hpp`, `native/render_quality.hpp`

## 变更历史

历史共有 7 次提交，近 90 天有 7 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 77% 的代码行（占提交数的 86%）。 该文件是本仓库的变更热点之一。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `entry/src/main/ets/pages/Index.ets`: 共同提交 7 次 (最近一次共同修改于 2026-12-01)
- `native/raw_decode.cpp`: 共同提交 4 次 (最近一次共同修改于 2026-11-25)
- `entry/src/main/ets/pages/FilmFrame.ets`: 共同提交 2 次 (最近一次共同修改于 2026-11-13)
- `entry/src/main/ets/entryability/EntryAbility.ets`: 共同提交 4 次 (最近一次共同修改于 2026-12-01)
- `entry/src/main/cpp/types/libspektralab/index.d.ts`: 共同提交 4 次 (最近一次共同修改于 2026-12-01)
