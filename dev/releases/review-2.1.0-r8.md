# SpektraLab 2.1.0 发行审阅（r8）

候选版本为 **2.1.0（16）**，构建源码为 `ee1ab0148cd0ca198b6a0cf8b5f6e6f5e153ae49`。验收记录更新于北京时间 **2026-12-03 09:26**。

## 本轮审阅修复

- 后台调色回填跨异步渲染核对调色版本、源图与渲染键。归零、切换源图及更换渲染键时丢弃过期结果。[调色回填](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778589362)
- 退出沉浸界面解除冻结时，主动读取当前窗口尺寸与系统安全区，覆盖旋转或窗口缩放期间产生的旧值。[窗口指标](https://github.com/MusherM/SpektraLab-Harmony/pull/16#discussion_r4778589367)

## 验证结果

- 16 项规则测试全部通过。针对性回归模拟了调色归零、源图更换、渲染键变化、窗口旋转期间冻结及退出后立即刷新。
- release 未签名 HAP 与发行 APP 的 ArkTS 字节码、原生库一致，均含 41 款边框所用的 37 张图层。发行 APP 通过验签，profile 为 `release`，渠道为 `app_gallery`。
- 五组 RAW 方向检查通过，并绑定本候选源码与签名发行 APP。
- 验收时无在线真机。本候选的安装、启动和业务复测待设备连接。历史验证见 [r6 真机记录](review-2.1.0-r6.md) 和 [r7 审阅修复记录](review-2.1.0-r7.md)。

## 材料校验值

| 材料 | SHA-256 |
| --- | --- |
| release 未签名 HAP | `dca6c5eb53255989b1110ab5b9bee91d954ffc81e0cff47f371a13ce68ff5351` |
| 发行签名 APP | `9d3a13308f1464e410eb1635f92212861dba5e49b937812497a707d61d39d34d` |
| 中文更新日志 | `e07ad05a8af89620a3f172d08972da2c7764751e219d83a4db262a57c24d98c2` |
| RAW 方向验收记录 | `9eafe0d5ac81ee31689e392b3a53312e4fb1f66d11fac40104b0aefd578d6064` |
| 完整材料清单 | `a3da1aa897f900f5dcc4ff2eb2a74dd87c9f6807dc20ac20bdfc11f6daef126a` |
| 边框资源清单 | `80d498bef7d7d9edad1bd4eadb7d780bcd2b9f4bb38aaf5b62b512d8eafe11d7` |
