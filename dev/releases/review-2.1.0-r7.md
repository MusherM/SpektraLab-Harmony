# SpektraLab 2.1.0 发行审阅（r7）

候选版本为 **2.1.0（16）**，构建源码为 `410a4ef42f261829858a9c2d03665cf531b988fc`。验收记录更新于北京时间 **2026-12-03 09:18**。

## PR #16 审阅修复

- 磁盘预览 JPEG 只用于快速显示。编辑时重新打开源图，源文件暂不可读时保持预览并允许重试。[源图回填](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778524654)
- 缓存写入失败后，当次批次停止落盘，使用内存中的相邻预览，避免同一失败任务反复调度。[缓存写入失败](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778524660)
- 颗粒分条继续复用带重叠行的有限内存缓冲。随机采样按全图像素坐标定位，同一张图的重叠行共享种子和采样坐标。[颗粒分条](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778524664)

## 验证结果

- 16 项规则测试通过。缓存故障注入覆盖落盘失败、源图不可读及恢复后的重新读取。
- 四个 Vulkan 颗粒相关着色器通过 SPIR-V 校验，并逐字节核对已打入签名 APP。
- release 未签名 HAP 与发行 APP 的 ArkTS 字节码、原生库一致，均含 41 款边框使用的 37 张图层。发行 APP 通过验签，profile 为 `release`，渠道为 `app_gallery`。
- 五组 RAW 方向检查通过，并绑定本候选源码与签名发行 APP。
- Mate 70 Air 已覆盖安装本候选的调试签名包。设备锁屏，启动、颗粒画面和 20 张批量预渲染的真机复测待解锁。[r6 当时的真机实测](review-2.1.0-r6.md)

## 材料校验值

| 材料 | SHA-256 |
| --- | --- |
| release 未签名 HAP | `6c55cfa4cd4432ec75dae75870634a2b5580b7f53e1e9974d5aa53197a9b9739` |
| 发行签名 APP | `727d1c29c9f64a28e8aa6c13dfca0baed51258f6a13698e617aee18c19ce8cf6` |
| 中文更新日志 | `e07ad05a8af89620a3f172d08972da2c7764751e219d83a4db262a57c24d98c2` |
| RAW 方向验收记录 | `387958b0815e82bd64650ae98380ea633762745b89781aa4e231f44fc2e7151f` |
| 完整材料清单 | `94da77c911ca859e34a75a8759f46aeff7c955fd50f9036ec67759e192987c6d` |
| 边框资源清单 | `80d498bef7d7d9edad1bd4eadb7d780bcd2b9f4bb38aaf5b62b512d8eafe11d7` |
