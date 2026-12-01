# 仓库概览: spektralab-harmony

# spektralab-harmony：概览

SpektraLab 是一款 HarmonyOS 胶片暗房应用，供摄影者用照片或相机 RAW 文件制作胶片风格照片。用户可以选择胶片和冲印材料，调整画面后导出照片。`README.md:1-15`

环境准备见 **快速开始**，主要操作背后的处理过程见 **工作原理**。

## 使用方法

1. 点击 `冲印同款`，将首页示例照片的材料组合应用到自己的照片。`README.md:9-15`
2. 从相册或文件选择器导入照片，以原始图像开始编辑。`README.md:9-15`
3. 选择胶片和冲印材料，查看不同组合的效果。`README.md:9-15`
4. 调整曝光、颗粒、光晕或眩光，并通过对比控件查看原图。`README.md:9-15`
5. 导出 JPEG、PNG 或设备支持编码的 HEIF 照片到相册。`README.md:9-15`

## 系统架构图

用户从启动入口或页面进入应用，页面将处理交给通用规则和原生接口。

```mermaid
flowchart TB
  subgraph tier_actor["使用者"]
    direction LR
    n_actor_user(["<b>应用用户</b><br/><small>启动应用并操作照片</small>"]):::actor
  end
  subgraph tier_surface["入口层"]
    direction LR
    n_entry_src_main_ets_pages["<b>编辑页面</b><br/><small>显示界面并处理交互</small>"]:::surface
    n_entry_src_main_ets_entryability["<b>应用启动入口</b><br/><small>加载编辑界面</small>"]:::surface
  end
  subgraph tier_engine["核心引擎"]
    direction LR
    n_entry_src_main_ets_common["<b>通用处理规则</b><br/><small>提供应用共享规则</small>"]:::engine
    n_entry_src_main_cpp_types_libspektralab["<b>原生接口类型</b><br/><small>定义原生接口类型</small>"]:::engine
  end
  n_actor_user -->|"启动应用"| n_entry_src_main_ets_entryability
  n_actor_user -->|"操作页面"| n_entry_src_main_ets_pages
  n_entry_src_main_ets_pages ==>|"调用处理规则"| n_entry_src_main_ets_common
  n_entry_src_main_ets_entryability -->|"调用共享规则"| n_entry_src_main_ets_common
  n_entry_src_main_ets_pages -->|"调用原生接口"| n_entry_src_main_cpp_types_libspektralab
  click n_entry_src_main_ets_pages "?page=module_page%3Aentry%2Fsrc%2Fmain%2Fets%2Fpages" "打开 编辑页面 页面"
  click n_entry_src_main_ets_entryability "?page=module_page%3Aentry" "打开 应用启动入口 页面"
  click n_entry_src_main_ets_common "?page=module_page%3Aentry%2Fsrc%2Fmain%2Fets%2Fcommon" "打开 通用处理规则 页面"
  click n_entry_src_main_cpp_types_libspektralab "?page=module_page%3Aentry%2Fsrc%2Fmain%2Fcpp%2Ftypes%2Flibspektralab" "打开 原生接口类型 页面"
  classDef actor stroke-dasharray:4 4
  classDef surface stroke-width:2px
  classDef engine stroke-width:1px
```

## 各部分如何配合

用户启动应用后，**Entry** 的启动入口加载编辑界面。页面根据状态显示照片选择器、批处理总览或编辑界面，再把用户选择的照片 URI 或批次索引交给相应处理函数。`entry/src/main/ets/pages/Index.ets:4644-4888`

**Entry** 的页面使用通用处理规则和原生接口类型，组织照片显示、材料选择与导出交互。用户选择的材料、边框或调整项决定页面呈现的控件。`entry/src/main/ets/pages/Index.ets:4540-4594`

图像处理交给原生渲染路径。普通图像的 `render` 接收像素缓冲区和尺寸；RAW 图像的 renderRaw 接收文件描述符，并在解码后返回像素缓冲区和尺寸。`native/editor_module.cpp:666-727`

**开发与构建脚本**准备原生库、配置文件和应用暂存内容，也读取应用规则及原生 RAW 处理代码。构建完成后，工程师在 DevEco Studio 中配置设备调试签名并运行 `entry` 模块。`README.md:16-37`

## 运行时会发生什么

- 调用方以 RAW 文件描述符和参数启动处理，成功时获得像素缓冲区及图像尺寸。流程详解：**renderRaw 工作流程**。`native/editor_module.cpp:666-727`
- 调用方以图像像素、尺寸和参数启动渲染，处理结果来自预览或全分辨率路径。流程详解：**render 工作流程**。`native/editor_module.cpp:349-507`
- 用户运行 `entry` 模块后，页面根据状态呈现照片选择、批处理或编辑界面。流程详解：**Index.build 工作流程**。`entry/src/main/ets/pages/Index.ets:4644-4888`

## 项目组成

| 部分 | 负责的内容 | 何时阅读 |
| --- | --- | --- |
| **Entry** | 照片编辑、批量调整和导出交互 | 修改应用页面或编辑交互时 |
| **开发与构建脚本** | 原生构建、应用暂存和开发检查 | 准备开发环境或检查处理规则时 |
| **RAW 解码与渲染质量** | RAW 解码、显示数据和渲染质量设置 | 修改 RAW 处理或渲染质量时 |
| **项目级构建配置** | 项目级构建配置 | 修改项目级构建配置时 |

## 新加入团队？按此顺序阅读

1. **快速开始**：安装应用、完成一次编辑并准备开发环境。
2. **工作原理**：了解主要操作及其背后的处理过程。
3. **Index.build 工作流程**：跟踪页面状态和用户交互。
4. **render 工作流程**：了解普通图像的渲染路径。
5. **renderRaw 工作流程**：了解 RAW 图像从文件描述符到像素的处理过程。
