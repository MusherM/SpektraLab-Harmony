# SpektraLab 2.1.0 发行审阅（r9）

候选版本为 **2.1.0（16）**，构建源码为 `d97b3d917fb530e9572260156e269f5b5262d6e3`。验收记录更新于北京时间 **2026-12-03 09:31**。

## 本轮审阅修复

返回已压实的批处理照片时，选有胶片与相纸的照片会等对应冲印预览回填后再调色。等待期间保留当前预览；原图调色继续直接处理原图。异步结果回填前会核对源图对象。[调色前恢复胶片预览](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778630733)

## 验证结果

- 针对性回归在 r8 复现问题，在 r9 覆盖胶片预览等待、回填失败及原图正常调色。16 项规则测试和 r8 针对性回归通过。
- release 未签名 HAP 与发行 APP 的 ArkTS 字节码、原生库一致，均含 41 款边框所用的 37 张图层。发行 APP 通过验签，profile 为 `release`，渠道为 `app_gallery`。
- 五组 RAW 方向检查通过，并绑定本候选源码与签名发行 APP。
- Mate 70 Air 已覆盖安装本候选的调试签名 HAP，设备锁屏，启动及业务复测待解锁。历史验证见 [r6 真机记录](review-2.1.0-r6.md)、[r7 审阅修复](review-2.1.0-r7.md) 和 [r8 审阅修复](review-2.1.0-r8.md)。

## 材料校验值

| 材料 | SHA-256 |
| --- | --- |
| release 未签名 HAP | `b1b286ce16dfc3c5c86fde6b602f94b0e68cc590b5060bd73e0ecdaa0c0ecce8` |
| 发行签名 APP | `113c478429387f4dd90fde2a6b9f9164052c2cfc5c7e9fa07ea38ab29539989b` |
| 中文更新日志 | `e07ad05a8af89620a3f172d08972da2c7764751e219d83a4db262a57c24d98c2` |
| RAW 方向验收记录 | `41115cb4c033f154f55431d0ef078fbbfbdd5d66e669f8404160f117b73d786c` |
| 完整材料清单 | `074b2e028b1c4ba52f4ad5f6195cc1cb077aa9d5d06638e646221005043b0a2c` |
| 边框资源清单 | `80d498bef7d7d9edad1bd4eadb7d780bcd2b9f4bb38aaf5b62b512d8eafe11d7` |
