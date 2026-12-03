# SpektraLab 2.1.0 发行审阅（r13）

候选版本为 **2.1.0（16）**，构建源码为 `6f1d57162d56bf3fb0fa183d4fbd59322c3993b7`。验收记录更新于北京时间 **2026-12-03 09:55**。

## 本轮审阅修复

- 清空材料等待读取源图时，较新的材料选择优先，旧清空请求不会覆盖当前照片或同组照片的材料。[材料选择竞态](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778781663)
- 切到只有解码输入的照片时，直接使用已解码数据冲印，复用后台解码并保留后台的内存优化。[接续后台解码](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778781673)

开发补充了已解码照片切换时的显示衔接，以及同步和重置过程中的材料请求校验。

## 验证结果

- 两项故障在 r11 复现。r13 的材料操作竞态、仅有解码输入时的冲印及此前的回填和快速切图复测通过，16 项规则测试全绿。
- release 未签名 HAP 与发行 APP 的 ArkTS 字节码、原生库一致，均含 41 款边框所用的 37 张图层。发行 APP 通过验签，profile 为 `release`，渠道为 `app_gallery`。
- 五组 RAW 方向检查通过，并绑定本候选源码与签名发行 APP。
- Mate 70 Air 已覆盖安装本候选的调试签名 HAP。设备锁屏，启动和业务复测待解锁。20 张批处理的历史实测见 [r6 真机记录](review-2.1.0-r6.md)。

## 材料校验值

| 材料 | SHA-256 |
| --- | --- |
| release 未签名 HAP | `523fbebc3dac216880b588c7443113732cc24212428fc00407bd7a7821b1a988` |
| 发行签名 APP | `8dfb40aa26718ba8aa5af6c63f9f42455e774f2ccf9fb349550132f9a4c5c3fb` |
| 中文更新日志 | `e07ad05a8af89620a3f172d08972da2c7764751e219d83a4db262a57c24d98c2` |
| RAW 方向验收记录 | `01a0693948c0b3ba7d8145e7ddbb92e66934589e95b20b71d52ede1721e3ecde` |
| 完整材料清单 | `c23331e6957cc0fe22132a1eb437c117bb216e4d8a523803494e6c0c2d5c5aca` |
| 边框资源清单 | `80d498bef7d7d9edad1bd4eadb7d780bcd2b9f4bb38aaf5b62b512d8eafe11d7` |
