# RAW 解码与渲染质量

# RAW 解码与渲染质量

RAW 解码与渲染质量负责把 RAW 图像解码为可用于显示和渲染的数据。

编辑器原生模块调用解码与显示代码，并使用渲染质量设置控制处理方式。解码入口接受文件路径或内存缓冲区，返回 `DecodedRaw`，也可以返回警告信息。`native/raw_decode.hpp:7-17`

**RAW 缓冲区解码流程**

```mermaid
sequenceDiagram
    participant Caller as 调用方
    participant Editor as 编辑器原生模块
    participant Decode as RAW 解码
    participant Worker as 解码工作线程
    participant Convert as 像素转换
    Caller->>Editor: 请求渲染 RAW
    Editor->>Editor: 读取 RAW
    Editor->>Decode: 解码内存缓冲区
    Decode->>Worker: 提交缓冲区
    Worker->>Worker: 在线程中解码
    Worker->>Worker: 处理已打开的图像
    Worker->>Convert: 尝试并行直接转换
    Convert->>Convert: 计算方向索引
```

## 从编辑器请求进入解码

编辑器的原生入口通过 `registerSpektraLab` 注册模块，并引入解码、显示和渲染质量定义。RAW 渲染调用依次经过 `renderRaw` 和 `readRaw`，随后进入缓冲区解码。使用默认解码选项时，`user_qual` 为 3，`half_size` 为 `false`。`native/editor_module.cpp:892-892`

| `user_qual` | 解码方式 |
|---|---|
| 3 | AHD 或 X-Trans 三遍处理，默认无损 |
| 2 | PPG 或 X-Trans 一遍处理 |
| 0 | Linear |

`native/raw_decode.hpp:8-11`

来源：`editor_module.cpp`, `raw_decode.hpp`

## 在线程中解码并转换像素

缓冲区解码先清空调用方提供的警告，再把数据和选项交给工作线程，最后返回解码结果并回填警告。处理已打开图像后，直接并行转换会尝试把 LibRaw 图像转换为带方向的 float32 RGB。该路径要求标准的 16 位三通道线性输出，并检查旋转、像素长宽比和尺寸；条件不满足时返回 `false`。直接转换使用与 LibRaw 匹配的方向索引，目的是避开额外的内存图像分配和两次顺序单线程处理。`native/raw_decode.cpp:21-80`

来源：`raw_decode.cpp`

## 计算显示增益并编码像素

显示处理先用矩阵把输入 RGB 计算为显示用线性 RGB。`display_gain` 用各通道的第 99 百分位估计显示白点，以补偿传感器余量，同时保持胶片处理的线性输入不变；没有有效像素时增益为 1，其他情况下增益限制在 1 到 16。逐像素编码会将非有限值设为零，应用增益后编码为 8 位 RGBA，并把 alpha 设为 255。`native/raw_display.hpp:84-93`

来源：`raw_display.hpp`

## 在渲染作用域内选择质量

渲染质量决定模糊混合的分辨率、IIR 计算精度和打印扫描处理方式。当前设置保存在各线程自己的状态中，`ScopedRenderQuality` 在创建时保存并替换该状态，在销毁时恢复原值。这样一个作用域内的设置可以在结束后还原。`native/render_quality.hpp:4-31`

| 质量设置 | 模糊混合 | IIR 计算 | 打印扫描 |
|---|---|---|---|
| `exact_quality()` | 全分辨率 | 双精度 | 精确光谱计算 |
| `fast_quality()` | 半分辨率 | float32 | 动态 GPU 烘焙的 65³ 三维查找表 |

`native/render_quality.hpp:6-16`

来源：`render_quality.hpp`, `render_quality.cpp`

## 安全修改

最近 90 天的变更集中在 `native/editor_module.cpp` 和 `native/raw_decode.cpp`，分别有 6 次和 4 次提交。`scripts/test-raw-worker.cpp` 引入解码定义，`scripts/test-raw-display.cpp` 引入显示定义，修改相应代码时可从这些测试文件开始检查。

来源：`editor_module.cpp`, `raw_decode.cpp`

## 从哪里开始阅读

- `editor_module.cpp`：了解编辑器如何接入解码、显示和质量设置。
- `raw_decode.cpp`：沿缓冲区处理路径查看工作线程和直接像素转换。
- `raw_display.hpp`：查看显示白点估计和像素编码。
- `render_quality.hpp`：查看质量预设及作用域内状态恢复。

## 模块连接

- 调用方：`scripts/`

### RAW 导出

[LibRaw 构建配置](native_app-libraw.cmake.md) 支持 HE/HE*。完整 RAW 导出可以将解码像素压成 16 位 RGB 上传，Vulkan 后端将其归一化。超过 400 万像素时，应用按 256 行分条冲印；导出会话在处理后释放已消费的中间图像。
