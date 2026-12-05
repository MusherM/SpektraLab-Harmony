# 文件: scripts/raw_orientation.py

# scripts/raw_orientation.py

## 概览

Use LibRaw and the app's shared ArkTS direction rules to check real RAW files.

该文件 定义了 `sha256`, `run`, `require_libraw` 和 其余 12 项。 该文件 属于 构建测试脚本 层，是该层的入口点。

## 公共 API

- `def sha256(path)`
- `def run(*command, text=False)`
- `def require_libraw(decoder)`
- `def pixels(image)`
- `def scores(actual, reference)`
- `def verify_case(case, working, reference, rules, output, node, decoder)`
- `def write_oriented_fixture(data, orientation, path)`
- `def source_file(case, directory)`
- `def public_case(case, fixtures, rules, output, node, decoder)`
- `SCRIPTS = Path(__file__).resolve().parent`
- `RULES = 'entry/src/main/ets/common/RawOrientationRules.ets'`
- `HOST = SCRIPTS / 'raw-orientation-host.mjs'`
- `MIN_SCORE = 0.60`
- `MIN_MARGIN = 0.08`
- `def main()`

## 变更历史

历史共有 2 次提交，近 90 天有 2 次。 最近一次提交于 2026-12-05。 **Musher** 编写了当前 100% 的代码行（占提交数的 100%）。

## 共同变更

与本文件常在同一提交中一并修改、但彼此没有直接导入关系的文件。

- `.github/workflows/tests.yml`: 共同提交 2 次 (最近一次共同修改于 2026-12-05)
