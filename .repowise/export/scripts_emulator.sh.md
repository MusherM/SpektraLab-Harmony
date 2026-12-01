# 文件: scripts/emulator.sh

# scripts/emulator.sh

## 概览

`emulator.sh` 定义了 `usage`, `require_tools`, `find_emu_target` 和 其余 12 项。

该文件 属于 Docs & Tooling 层，是该层的入口点。

## 公共 API

- `def require_tools`
- `def ensure_emu_connected`
- `def find_emu_target`
- `def probe_and_switch_audio`
- `def restore_audio`
- `def cmd_setup`
- `def cmd_build`
- `def usage`
- `def cmd_start`
- `def cmd_stop`
- `def cmd_status`
- `def cmd_run`
- `def cmd_screenshot`
- `def cmd_push_photos`
- `def cmd_logs`
