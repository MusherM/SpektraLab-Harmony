# 开发与构建脚本

# 开发与构建脚本

开发脚本帮助工程师构建应用、管理模拟器并检查素材和 RAW 处理规则。

工程师运行这些脚本来准备开发环境和验证应用。脚本使用模拟器配置、照片或 RAW 文件，也读取应用共享规则，并输出构建结果、检查结果或模拟器状态。

## 准备构建与模拟器

`build-native.sh`、`setup-jpeg.sh` 和 `stage-app.sh` 分别对应原生构建、JPEG 环境准备和应用暂存。模拟器脚本的 `setup` 命令会按需安装 HarmonyOS 镜像并创建模拟器实例；`build` 命令通过 DevEco 自带的 `hvigorw` 构建已签名的调试 HAP。模拟器名称、系统版本、屏幕配置和 HDC 端口可以通过环境变量覆盖。`scripts/emulator.sh:30-56`

来源：`build-native.sh`, `setup-jpeg.sh`, `emulator.sh`

## 启动模拟器并运行应用

`start` 以冷启动方式启动模拟器，等待 HDC 就绪，并在 QEMU 初始化期间自动绕过造成阻塞的虚拟 CoreAudio 设备。`run` 默认先构建，再安装应用、启动 `EntryAbility` 并检查进程；使用 `--no-build` 可跳过构建。`start` 的 `--no-window` 选项控制是否显示窗口。`scripts/emulator.sh:30-56`

需要连接模拟器时，脚本先查找 HDC 列出的本地回环地址目标；如果没有找到，但预期端口正在监听，就尝试连接该端口并再次查找。仍找不到目标时，脚本报错并提示先运行 `./scripts/emulator.sh start`。模拟器 CLI 或 HDC 不可执行时，工具检查也会报错退出。`scripts/emulator.sh:58-79`

| 命令 | 用途 |
|---|---|
| `status` | 查看模拟器进程、HDC 目标、系统与 ABI 信息，以及应用进程。 |
| `screenshot` | 通过 `snapshot_display` 将屏幕保存到本地文件。 |
| `push-photos` | 将照片推送到模拟器的 Download 目录，供文件选择导入测试使用。 |
| `logs` | 查看 `spektralab.log`，或使用 `--hilog` 查看过滤后的日志。 |
| `stop` | 正常停止模拟器并等待其退出。 |

`scripts/emulator.sh:30-56`

来源：`emulator.sh`

## 检查素材文件名与 RAW 方向

素材文件名检查通过 `test-material-filenames.mjs` 使用 `material-filenames.mjs` 中的名称、导出标题和文件名配对规则。后者导入应用共享的 `MaterialNames.ets`，因此修改素材命名规则时，可以从这组脚本追踪检查入口与共享定义。`scripts/material-filenames.mjs`

RAW 方向测试通过原生测试程序读取 LibRaw 版本，要求与应用相同的 0.23.0-Snapshot202611。CI 检查四种公开机型，发行验收另含华为 DNG。见 [方向验证](scripts_raw_orientation.py.md) 与 [源码准备](scripts_setup-libraw.sh.md)。

来源：`material-filenames.mjs`, `test-material-filenames.mjs`, `raw_orientation.py`

## 安全修改与验证

`test-material-filenames.mjs` 检查素材文件名相关规则。`test-raw-display.cpp` 检查 RAW 显示增益、像素输出和输入数据保持不变，并覆盖热点与无效像素。`scripts/test-raw-display.cpp:6-31`

`test-raw-worker.cpp` 对同一 RAW 文件执行重复解码和并发解码，比较结果指纹，同时检查缺失输入会被拒绝。最近 90 天的变更记录中，`stage-app.sh` 和 `test-border-framing.mjs` 各有两次提交。`scripts/test-raw-worker.cpp:29-72`

来源：`test-material-filenames.mjs`, `test-raw-display.cpp`, `test-raw-worker.cpp`

## 从哪里开始阅读

- `emulator.sh`：先了解模拟器准备、启动、构建和运行的命令入口。
- `material-filenames.mjs`：查看素材命名检查所使用的共享定义。
- `raw_orientation.py`：查看真实 RAW 方向检查所指向的规则和辅助脚本。
- `test-raw-worker.cpp`：查看重复解码、错误输入和并发调用的验证方式。

## 模块连接

- 依赖：仓库根目录, `entry/src/main/ets/common/`, `external:node:assert/`, `native/`

### 集成回归

生成材料目录 stocks.json 后，使用 [主机测试入口](scripts_test-host.sh.md) 运行规则、RAW 显示和冲印画质隔离测试。设备导出与相册回读的运行条件见 [回归验收](../../dev/testing/README.md)。
