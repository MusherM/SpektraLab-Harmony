# SpektraLab 2.1.0 发行审阅（r12）

候选版本为 **2.1.0（16）**，构建源码为 `d591d32f8865886c79584ee5fb659175c2928ab2`。验收记录更新于北京时间 **2026-12-03 09:51**。

## 本轮审阅修复

- 清空材料等待读取源图时，较新的材料选择优先，旧清空请求不会覆盖当前照片或同组照片的材料。[材料选择竞态](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778781663)
- 切到只有解码输入的照片时，直接使用已解码数据冲印，复用后台解码并保留后台的内存优化。[接续后台解码](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778781673)

## 验证结果

- 两项故障在 r11 复现，r12 的材料操作竞态与仅有解码输入时的冲印回归通过。16 项规则测试和此前的缓存、回填与调色定向回归通过。
- release 未签名 HAP 与发行 APP 的 ArkTS 字节码、原生库一致，均含 41 款边框所用的 37 张图层。发行 APP 通过验签，profile 为 `release`，渠道为 `app_gallery`。
- 五组 RAW 方向检查通过，并绑定本候选源码与签名发行 APP。
- Mate 70 Air 已覆盖安装本候选的调试签名 HAP。设备锁屏，启动和业务复测待解锁。20 张批处理的历史实测见 [r6 真机记录](review-2.1.0-r6.md)。

## 材料校验值

| 材料 | SHA-256 |
| --- | --- |
| release 未签名 HAP | `4947a87f9679f8e959c0785310bc6cf0efbc561f5dd78f93b87597ac1f65157b` |
| 发行签名 APP | `974a0fec53e104e7b593f3e4bf7a1fc6bf63557404849738632bcbb27dd093ff` |
| 中文更新日志 | `e07ad05a8af89620a3f172d08972da2c7764751e219d83a4db262a57c24d98c2` |
| RAW 方向验收记录 | `6a9898ed0e985d39a6953e2017f13d7ff0f634b462efb64c0c96da9d8dbbb375` |
| 完整材料清单 | `0ccbbe25aa460b184ad11aa57326b5a6a5ca1fdba0ede983e0a4f62b93734de2` |
| 边框资源清单 | `80d498bef7d7d9edad1bd4eadb7d780bcd2b9f4bb38aaf5b62b512d8eafe11d7` |
