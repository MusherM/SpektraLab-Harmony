# 快速开始

# 快速开始

完成首次使用后，你将在设备上运行 `entry` 模块，并使用由 ArkTS 界面和 C++/Vulkan 引擎组成的应用。`README.md:16-37`

## 安装

在 macOS 构建主机上安装 DevEco Studio、HarmonyOS 26.0.0 SDK 和原生工具链，并准备 Git、Ninja、jq、rsync、uv 及主机上的 `glslang` 可执行文件。`README.md:16-37`

```sh
git clone --recurse-submodules https://github.com/JamesQiu2005/SpektraLab.git ../SpektraLab-engine
git -C ../SpektraLab-engine checkout 445e314e28b9b455d2457471fadaffd28c07270b
git -C ../SpektraLab-engine submodule update --init --recursive

export SPEKTRALAB_SOURCE_DIR="$(cd ../SpektraLab-engine && pwd)"
export GLSLANG="$(command -v glslang)"
cp -n build-profile.example.json5 build-profile.json5
```

执行完成后，检查引擎仓库及其子模块是否已检出，并确认 build-profile.json5 存在。`README.md:16-37`

## 构建原生引擎

从本仓库根目录运行原生构建脚本。若原生 SDK 不在 DevEco Studio 的 macOS 默认位置，运行前先设置 `OHOS_NATIVE_SDK`。`README.md:16-37`

```sh
bash scripts/build-native.sh
```

## 准备并运行应用

准备应用所需的原生库、配置文件和许可证声明，然后在 DevEco Studio 中打开本仓库，为设备配置调试签名并运行 `entry` 模块。`README.md:16-37`

```sh
bash scripts/stage-app.sh
```

## 接下来阅读

- **工作原理**：了解应用的整体运行方式。
- **renderRaw 工作流程**：了解 renderRaw 的处理过程。
- **render 工作流程**：了解 `render` 的处理过程。
- **Index.build 工作流程**：了解 Index.build 的处理过程。

下一篇：**工作原理**
