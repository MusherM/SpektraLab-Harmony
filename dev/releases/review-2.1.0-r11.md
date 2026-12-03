# SpektraLab 2.1.0 发行审阅（r11）

候选版本为 **2.1.0（16）**，构建源码为 `886118a423674832a3940093c23b44539e69f707`。验收记录更新于北京时间 **2026-12-03 09:43**。

## 本轮审阅修复

- 源文件暂不可读时，派生回填结束后会释放任务状态。文件恢复可读后能重新回填胶片预览。[回填重试](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778714557)
- 冲印等待读取源图期间切换照片时，旧请求取消后继续处理新照片，以新请求的编辑状态为准。[切图冲印](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778714567)

## 验证结果

- 两项故障在 r10 复现，r11 的源文件恢复和异步切图回归通过。16 项规则测试、落盘异常和胶片预览等待回归通过。
- release 未签名 HAP 与发行 APP 的 ArkTS 字节码、原生库一致，均含 41 款边框所用的 37 张图层。发行 APP 通过验签，profile 为 `release`，渠道为 `app_gallery`。
- 五组 RAW 方向检查通过，并绑定本候选源码与签名发行 APP。
- Mate 70 Air 已覆盖安装本候选的调试签名 HAP。设备锁屏，启动和业务复测待解锁。20 张批处理的历史实测见 [r6 真机记录](review-2.1.0-r6.md)。

## 材料校验值

| 材料 | SHA-256 |
| --- | --- |
| release 未签名 HAP | `ec89cd08f0b715ef3964133578c6b1359f061deeb9ed9a82ed8a1eb5936a1d18` |
| 发行签名 APP | `fa759f463fd3bab18ad0d85b8e36c0b7337423413dfb14f2c281d2867836b2a1` |
| 中文更新日志 | `e07ad05a8af89620a3f172d08972da2c7764751e219d83a4db262a57c24d98c2` |
| RAW 方向验收记录 | `0b80034edf7947aaaa6b0a5f2e03304b68126a1200e25d3ba6bf847b0c4943d8` |
| 完整材料清单 | `31e4e619e383a2e6c797324eec5cc77507fc039807e2ddcfe3b75028b64bbfa1` |
| 边框资源清单 | `80d498bef7d7d9edad1bd4eadb7d780bcd2b9f4bb38aaf5b62b512d8eafe11d7` |
