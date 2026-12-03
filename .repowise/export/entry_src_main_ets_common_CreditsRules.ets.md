# 文件: entry/src/main/ets/common/CreditsRules.ets

# entry/src/main/ets/common/CreditsRules.ets

## 概览

`CreditsRules.ets` 定义了 `REFRESH_DARKROOM_WINDOW_METRICS`, `CreditsTimeline`, `OpticalSceneState` 和 其余 20 项。 该文件 被 `entry/src/main/ets/entryability/EntryAbility.ets`, `entry/src/main/ets/pages/Credits.ets`, `entry/src/main/ets/pages/Index.ets` 和 `scripts/test-credits-rules.mjs` 导入。

## 公共 API

- `REFRESH_DARKROOM_WINDOW_METRICS: string = 'refreshDarkroomWindowMetrics'`
- `WORDMARK_HOLD_MS: number = 1200`
- `WORDMARK_HAPTIC_HINT_MS: number = 320`
- `WORDMARK_MOVE_CANCEL_VP: number = 18`
- `CREDITS_AUTO_EXIT_MS: number = 0`
- `CREDITS_REDUCED_AUTO_EXIT_MS: number = 0`
- `CREDITS_EXIT_TRANSITION_MS: number = 420`
- `CREDITS_HEARTBEAT_BPM: number = 40`
- `CREDITS_HEARTBEAT_PERIOD_MS: number`
- `CREDITS_HEARTBEAT_S1_UP_MS: number = 110`
- `CREDITS_HEARTBEAT_S1_DOWN_MS: number = 145`
- `CREDITS_HEARTBEAT_S2_DELAY_MS: number = 280`
- `CREDITS_HEARTBEAT_S2_UP_MS: number = 95`
- `CREDITS_HEARTBEAT_S2_DOWN_MS: number = 260`
- `interface CreditsHapticEvent`
- `interface CreditsTimeline`
- `interface OpticalSceneState`
- `function computeWordmarkHoldProgress(elapsedMs: number) -> number`
- `function shouldTriggerWordmarkCredits(elapsedMs: number, cancelled: boolean) -> boolean`
- `function shouldPulseWordmarkHoldHint(elapsedMs: number, hintPulsed: boolean, cancelled: boolean) -> boolean`
- `function isWordmarkTouchCancelled(deltaX: number, deltaY: number) -> boolean`
- `function computeNextHeartbeatDelayMs(originMs: number, nextCycleIndex: number, nowMs: number) -> number`
- `function buildCreditsTimeline(reducedMotion: boolean) -> CreditsTimeline`
- `function evaluateOpticalScene(elapsedMs: number, reducedMotion: boolean) -> OpticalSceneState`

## 调用方

- `entry/src/main/ets/entryability/EntryAbility.ets`, `entry/src/main/ets/pages/Credits.ets`, `entry/src/main/ets/pages/Index.ets`
- `scripts/test-credits-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
