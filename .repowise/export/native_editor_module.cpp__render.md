# render 工作流程

# render 工作流程

调用 `render` 时，调用方传入资源路径、像素缓冲区、图像尺寸和参数 JSON，并可选择渲染质量与预览缓存策略。操作取得渲染引擎后，按图像尺寸进入预览或全分辨率导出路径；后台预渲染路径直接返回 `finishRender` 的结果。参数无效、操作被取消或引擎创建失败时，流程提前中断。`native/editor_module.cpp:349-507`

本页沿一次调用跟踪输入校验、引擎复用、预览分支和导出参数处理。有关质量设置及相关原生模块，参见 **RAW 解码与渲染质量**；有关另一条操作路径，参见 **renderRaw 工作流程**。

## 流程概览

1. 读取调用参数，选定质量并检查取消状态。
2. 校验像素缓冲区和尺寸，交出有效图像输入。
3. 按资源路径取得引擎，并维护预览缓存。
4. 按图像尺寸和缓存策略处理预览。
5. 全分辨率导出时调整参数并创建会话。

**渲染数据流**

```mermaid
flowchart LR
    A["调用参数"] -->|"参数与质量选择"| B["校验输入"]
    B -->|"资源路径与有效图像"| C["取得引擎"]
    C -->|"引擎与预览输入"| D["处理预览"]
    C -->|"引擎与导出输入"| E["准备全分辨率导出"]
    D -->|"会话与图像尺寸"| F["渲染结果"]
    D -->|"输入哈希与参数字段"| G["预览缓存"]
    E -->|"重置缓存"| G
    E -->|"导出参数"| H["导出会话"]
```

## 读取参数并选择质量

入口先持有 `resourcesMutex`，读取最多八个参数，并要求至少包含资源、像素、宽度、高度和参数 JSON。`fastMode` 为真时选择 `fast_quality`，否则选择 `exact_quality`；`ScopedRenderQuality` 保存当前质量并设置所选质量，随后流程检查操作是否已取消。`native/editor_module.cpp:349-371`

## 校验图像输入

流程读取资源路径和参数 JSON，再从 `ArrayBuffer` 取得像素地址与字节数。宽度和高度必须非零，缓冲区必须存在，其字节数也必须与图像尺寸及当前输入格式对应；校验通过后，资源路径进入引擎获取阶段，像素和尺寸继续用于后续分支。`native/editor_module.cpp:372-382`

## 取得或替换引擎

引擎是由资源路径创建并供渲染使用的对象；路径相同时，`acquireEngine` 返回已缓存的引擎。没有缓存或路径发生变化时，它先重置预览缓存和旧引擎，再创建新引擎并记录路径；创建失败则抛出底层错误。`native/editor_module.cpp:130-139`

## 处理预览

预览是像素总数不超过 `previewSessionMaxPixels` 的图像处理路径。启用 `preservePreviewCache` 时，后台预渲染使用临时会话，让当前照片的预览缓存保持可用，随后将会话和尺寸交给 `finishRender`；另一条预览路径计算输入缓冲区哈希，并解析参数字段以构建与上次字段的差量 JSON。`native/editor_module.cpp:384-426`

## 准备全分辨率导出

全分辨率单次导出先重置预览会话，以释放 GPU 内存，再将参数和尺寸交给 `applyStripedPolicy`。图像超过 `kStripedExportPixelThreshold` 且参数能解析为扁平 JSON 对象时，该策略写入 `"striped":true` 和 `"strip_rows":256`，生成的参数随后用于导出路径；否则它保留原参数。`native/editor_module.cpp:233-253`

## 其他结束方式

| 条件 | 发生的情况 | 位置 |
|---|---|---|
| 参数少于五个或读取调用参数失败 | 抛出所需输入的错误。 | `native/editor_module.cpp:349-355` |
| 像素缓冲区或尺寸无效 | 抛出 `Invalid RGBA image` 错误。 | `native/editor_module.cpp:374-381` |
| 操作已取消 | `checkCancelled` 抛出 `Cancelled`。 | `native/editor_module.cpp:56-58` |
| 引擎创建失败 | 抛出 `spk_last_error` 返回的错误。 | `native/editor_module.cpp:130-139` |
| 后台预渲染完成 | 直接返回 `finishRender` 的结果。 | `native/editor_module.cpp:384-416` |
| 导出参数无法解析为扁平对象 | 保留原参数并继续导出路径。 | `native/editor_module.cpp:233-236` |

## 接下来阅读

- **RAW 解码与渲染质量**：了解渲染入口及其质量、缓存和参数处理代码。
- **renderRaw 工作流程**：跟踪另一条主要操作路径。
- **Index.build 工作流程**：了解另一项主要操作的处理过程。