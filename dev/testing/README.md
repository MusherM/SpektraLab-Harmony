# SpektraLab 回归验收

## 开发和 PR

在候选工作树根目录运行 `bash scripts/test-host.sh`。需要 Node.js 24、C++20 编译器，以及已按项目 README 生成的 `stocks.json`。首次只跑主机测试时，也可按 `.github/workflows/tests.yml` 的 Generate the material catalog 步骤，从固定版本的引擎目录生成材料目录。Linux 的 RAW 显示测试启用 OpenMP。

PR 的 Regression tests 还通过固定 LibRaw 版本编译 `scripts/native-tests`，运行带 RAW 文件参数的 `test_raw_worker`。它检查同一输入经路径与借用 FD 得到的预览尺寸和像素、截短数据后恢复、调用线程退出、并发解码。公开方向样片的来源、哈希和参考 JPEG 位于 `scripts/fixtures/raw-orientation.json`，下载、编译和运行命令见该工作流。应用商店继续使用含华为 DNG 的候选方向验收。

## 模拟器

使用专用 API 26 中文手机模拟器，先用 `bash scripts/emulator.sh start` 启动，在 PATH 中提供 HDC 和 libjpeg-turbo 的 djpeg。使用 `hdc list targets` 选中本次目标。以下命令中的目录必须是本轮的新目录。用例会安装指定 HAP、重启应用，写入 Download 样片、相册成品和测试设备的输出格式与画质设置。

```sh
uv run --no-project --with pillow python scripts/test-emulator-export.py "$target" "$run/batch" --hap "$candidate_hap"
uv run --no-project --with pillow python scripts/test-emulator-export.py "$target" "$run/single" --single --hap "$candidate_hap"
```

传入 `--large-jpg` 可用 1800 万至 2400 万像素的 JPEG 检查全分辨率解码、加边框、编码与相册提交。批量场景从仓库内的首页样图生成 20 个不同尺寸的输入，进入系统文件选择器，整组加 Kodak 400UC 边框，一次点击系统保存。按每个预期文件名比较操作前后的相册 URI 集合、逐张完整解码，并检查输出宽度与边框比例。单张场景切换格式、画质并冷启动，取消一次旋转、应用一次右转，校验实际 PNG 格式、尺寸，以及缩放后的 RGB 像素与顺时针参考图的平均通道误差。

保存与恢复改动另测停止结束、停止续存及强停恢复。在**单独的测试工作树**执行 `git apply scripts/fixtures/batch-export-delay.patch`，使用与候选相同的引擎、边框、签名和构建流程打 debug HAP。该补丁在第 10 张编码后等待 68 秒，使准备过程跨过一分钟；写入第 10 张之前另留 12 秒操作窗口。构建依赖与主工作树相同，边框使用项目维护的完整图层资产。将探针 HAP 只安装到模拟器。

```sh
uv run --no-project --with pillow python scripts/test-emulator-export.py "$target" "$run/stop" --interrupt stop --hap "$probe_hap"
uv run --no-project --with pillow python scripts/test-emulator-export.py "$target" "$run/restart" --interrupt restart --hap "$probe_hap"
```

另外执行同一命令并传入 `--interrupt dismiss`，在保存 9 张后停止并点「完成」。按页面承诺，系统媒体库应仅新增 9 项，逐张可解码；出现额外零字节条目即为发行阻塞。真机可在 `--mixed` 上叠加 `--interrupt dismiss`，以实际停止时的页面计数为预期值。

停止续存和重启用例都先观察到相册已保存 9 张。第一项通过页面停止后续存，第二项强停进程、重选同一批、应用同样的边框再保存。停止或强停时从相册完整解码前 9 张，续存完成后比对这 9 项的 URI 和 SHA-256。整批始终使用首次导出前的相册基线。另在探针包上运行普通批量用例，覆盖慢批次免二次授权。完成后安装回候选 HAP。

## 真机

在支持胶片 GPU 路径的中文手机上指定设备，准备包含七份已获准测试的 RAW 的目录。脚本组合这七张原片及 13 张不同尺寸的 JPG，用整组 Kodak Gold 200、高质量 JPEG 导出。完整解码、逐源名称与新增 URI 数是通过条件。模拟器和手机的系统选择器版本分别使用对应的选择与确认控件。供参考的公开 CR2、NEF、ARW、RAF 来源见 RAW 样片清单，其余机型用有来源和哈希记录的样片，实拍华为 DNG 可使用发行验收库。

```sh
uv run --no-project --with pillow python scripts/test-emulator-export.py "$phone" "$run/mixed" --mixed "$raw_dir" --hap "$candidate_hap"
uv run --no-project --with pillow --with pillow-heif python scripts/test-emulator-export.py "$phone" "$run/heif" --single --heif --hap "$candidate_hap"
```

针对图库内原图、同名照片或复现用户批次，可单独运行 `scripts/check-album-images.py before <设备> <预期名称文件> <新目录>`，从产品入口实际导出，再用相同参数运行 `verify`。名称文件每个输入一行，同名保留多行。JPEG 使用严格解码，PNG 和 HEIF 分别需 Pillow 和 Pillow-HEIF。保存 `before.json`、`verified.json`、逐张成品及应用完成记录。复测用户图库时，输入仍由测试者指定。批量自动化在点击「导出」前启动采样并等待首个样本。每次按当前应用 PID 读取 hidumper Total PSS，等待 0.5 秒后再次采样，记录起止时间和查询错误。正常完成时包含结果页样本。原始数据保存在 `memory.jsonl`。完整批次可传 `--max-pss-bytes 1000000000`，脚本同时要求相册验证通过、采样无错误、采样峰值在限额以内。内存敏感改动另外采集预览阶段；报告区分两段的时间范围、间隔与采样峰值。

## 发行产物

对公开 HAP 和商店 APP 各执行一次。APP 检查实际内嵌的 HAP。

```sh
uv run --no-project python scripts/check-package-materials.py "$release_hap"
uv run --no-project python scripts/check-package-materials.py "$signed_app"
```

核对原生库、引擎固定文件清单和内容 stamp、与应用材料枚举一致的胶片和相纸目录、各 profile 与封面、全部文件边框。4 款代码生成的边框在页面上另作抽查。引擎清单随固定引擎版本和发行资源更新一同审阅。将设备、系统、提交、安装包与发行包哈希、测试日志和成品核验结果写入发行审阅，记录设备差异和待测项。
