# 文件: entry/src/main/ets/common/CreditsRules.ets

# entry/src/main/ets/common/CreditsRules.ets

## 概览

`CreditsRules.ets` 定义了 `CreditsFilmFrame`, `CreditsTimeline`, `computeWordmarkHoldProgress` 和 其余 12 项。 该文件 被 `entry/src/main/ets/pages/Credits.ets`, `entry/src/main/ets/pages/Index.ets` 和 `scripts/test-credits-rules.mjs` 导入。

## 公共 API

- `function buildCreditsFilmFrames(filmNames: string[], maxFrames: number = 12) -> CreditsFilmFrame[]`
- `function buildCreditsTimeline(reducedMotion: boolean) -> CreditsTimeline`
- `function computeWordmarkHoldProgress(elapsedMs: number) -> number`
- `function shouldTriggerWordmarkCredits(elapsedMs: number, cancelled: boolean) -> boolean`
- `function shouldPulseWordmarkHoldHint(elapsedMs: number, hintPulsed: boolean, cancelled: boolean) -> boolean`
- `function isWordmarkTouchCancelled(deltaX: number, deltaY: number) -> boolean`
- `function formatDxFrameCode(index: number) -> string`
- `WORDMARK_HOLD_MS: number = 1200`
- `WORDMARK_HAPTIC_HINT_MS: number = 320`
- `WORDMARK_MOVE_CANCEL_VP: number = 18`
- `CREDITS_AUTO_EXIT_MS: number = 9000`
- `CREDITS_REDUCED_AUTO_EXIT_MS: number = 5200`
- `FILM_STRIP_TILT_DEG: number = -8`
- `interface CreditsFilmFrame`
- `interface CreditsTimeline`

## 调用方

- `entry/src/main/ets/pages/Credits.ets`, `entry/src/main/ets/pages/Index.ets`
- `scripts/test-credits-rules.mjs`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-12-01。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
