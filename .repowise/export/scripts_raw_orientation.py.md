# 文件: scripts/raw_orientation.py

# scripts/raw_orientation.py

## 概览

Use LibRaw and the app's shared ArkTS direction rules to check real RAW files.

该文件 定义了 `sha256`, `run`, `require_libraw` 和 其余 13 项。 该文件 属于 Docs & Tooling 层，是该层的入口点。

## 公共 API

- `def sha256(path)`
- `def run(*command, text=False)`
- `def require_libraw()`
- `def pixels(image)`
- `def scores(actual, reference)`
- `def verify_case(case, working, reference, rules, output, node)`
- `def write_oriented_fixture(data, orientation, path)`
- `def source_file(case, directory)`
- `def public_case(case, fixtures, rules, output, node)`
- `SCRIPTS = Path(__file__).resolve().parent`
- `RULES = 'entry/src/main/ets/common/RawOrientationRules.ets'`
- `HOST = SCRIPTS / 'raw-orientation-host.mjs'`
- `LIBRAW_VERSION = (0, 22, 2)`
- `MIN_SCORE = 0.60`
- `MIN_MARGIN = 0.08`
- `def main()`

## 变更历史

历史共有 1 次提交，近 90 天有 1 次。 最近一次提交于 2026-11-23。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。
