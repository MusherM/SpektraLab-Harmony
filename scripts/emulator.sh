#!/usr/bin/env bash
set -euo pipefail

# SpektraLab HarmonyOS Emulator Development Helper
# Works alongside the existing real-device HDC workflow without modifying build-profile.json5.

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DEVECO_APP="${DEVECO_APP:-/Applications/DevEco-Studio.app}"
EMU_BIN="${EMU_BIN:-$DEVECO_APP/Contents/tools/emulator/Emulator}"
SDK_HOME="${DEVECO_SDK_HOME:-$DEVECO_APP/Contents/sdk}"
HDC_BIN="${HDC_BIN:-$SDK_HOME/default/openharmony/toolchains/hdc}"
HVIGOR_BIN="${HVIGOR_BIN:-$DEVECO_APP/Contents/tools/hvigor/bin/hvigorw}"
NODE_BIN_DIR="${NODE_BIN_DIR:-$DEVECO_APP/Contents/tools/node/bin}"

EMU_NAME="${SPEKTRALAB_EMU_NAME:-SpektraLab_Phone}"
EMU_OS_VERSION="${SPEKTRALAB_EMU_OS:-HarmonyOS 7.0.0(26.0.0)}"
EMU_PROFILE="${SPEKTRALAB_EMU_PROFILE:-Mate 70 Pro}"
EMU_MEMORY_GB="${SPEKTRALAB_EMU_MEMORY_GB:-6}"
EMU_STORAGE_GB="${SPEKTRALAB_EMU_STORAGE_GB:-8}"
EMU_INSTANCE_PATH="${SPEKTRALAB_EMU_INSTANCE_PATH:-$HOME/.Huawei/Emulator/deployed}"
EMU_IMAGE_ROOT="${SPEKTRALAB_EMU_IMAGE_ROOT:-$HOME/Library/Huawei/Sdk}"
EMU_PORT="${SPEKTRALAB_EMU_PORT:-5555}"

BUNDLE_NAME="app.spektralab.musher"
ABILITY_NAME="EntryAbility"
HAP_PATH="$ROOT_DIR/entry/build/default/outputs/default/entry-default-signed.hap"
APP_LOG_PATH="/data/app/el2/100/base/$BUNDLE_NAME/haps/entry/files/spektralab.log"
DOWNLOAD_DIR="/storage/media/100/local/files/Docs/Download"

usage() {
  cat <<'EOF'
Usage: scripts/emulator.sh <command> [args]

Commands:
  setup                       Accept license, install HarmonyOS 7.0.0(26.0.0) image if needed,
                              and create the SpektraLab_Phone arm64 emulator instance.
  start [--no-window]         Start the emulator (coldboot), auto-bypassing blocking virtual
                              CoreAudio devices during QEMU init, and wait until HDC is ready.
  stop                        Stop the emulator gracefully and wait for exit.
  status                      Show emulator process, HDC target, OS/ABI info, and app process.
  build                       Build debug signed HAP via DevEco's bundled hvigorw.
  run [--no-build]            Build (unless --no-build), install onto the running emulator,
                              launch EntryAbility, and verify the process is running.
  test-editor <new-dir> [options]   Run picker/editor/settings regression on the installed candidate.
  screenshot [out.jpeg]       Capture emulator screen via snapshot_display to local file.
  push-photos [file ...]      Push sample photos into emulator Download dir (defaults to 4 built-in
                              home samples) for "导入 -> 从文件选择" testing.
  logs [--hilog]              Show spektralab.log (or filtered hilog with --hilog).

Environment overrides:
  SPEKTRALAB_EMU_NAME         Emulator instance name (default: SpektraLab_Phone)
  SPEKTRALAB_EMU_OS           HarmonyOS image version (default: HarmonyOS 7.0.0(26.0.0))
  SPEKTRALAB_EMU_PROFILE      Screen profile (default: Mate 70 Pro)
  SPEKTRALAB_EMU_PORT         Expected HDC loopback port (default: 5555)
  DEVECO_APP                  DevEco Studio app path (default: /Applications/DevEco-Studio.app)
EOF
}

require_tools() {
  [[ -x "$EMU_BIN" ]] || { echo "Error: Emulator CLI not found at $EMU_BIN" >&2; exit 1; }
  [[ -x "$HDC_BIN" ]] || { echo "Error: hdc not found at $HDC_BIN" >&2; exit 1; }
}

find_emu_target() {
  "$HDC_BIN" list targets 2>/dev/null | tr -d '\r' | grep -E '^127\.0\.0\.1:[0-9]+$' | head -n 1 || true
}

ensure_emu_connected() {
  local target
  target="$(find_emu_target)"
  if [[ -z "$target" ]] && lsof -nP -iTCP:"$EMU_PORT" -sTCP:LISTEN >/dev/null 2>&1; then
    "$HDC_BIN" tconn "127.0.0.1:$EMU_PORT" >/dev/null 2>&1 || true
    target="$(find_emu_target)"
  fi
  if [[ -z "$target" ]]; then
    echo "Error: No emulator connected in hdc. Run './scripts/emulator.sh start' first." >&2
    exit 1
  fi
  echo "$target"
}

# Detect if the current macOS default CoreAudio output device blocks AudioDeviceCreateIOProcID
# (for example virtual drivers such as BlackHole 2ch). If so, return "<orig_id>:<fallback_id>".
probe_and_switch_audio() {
  if [[ "$(uname -s)" != "Darwin" ]] || ! command -v swift >/dev/null 2>&1; then
    echo ""
    return 0
  fi
  swift -e '
import CoreAudio
import Foundation

func getDefaultOutput() -> AudioDeviceID {
  var addr = AudioObjectPropertyAddress(
    mSelector: kAudioHardwarePropertyDefaultOutputDevice,
    mScope: kAudioObjectPropertyScopeGlobal,
    mElement: kAudioObjectPropertyElementMain
  )
  var id: AudioDeviceID = 0
  var size = UInt32(MemoryLayout<AudioDeviceID>.size)
  AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id)
  return id
}

func setDefaultOutput(_ id: AudioDeviceID) {
  var addr = AudioObjectPropertyAddress(
    mSelector: kAudioHardwarePropertyDefaultOutputDevice,
    mScope: kAudioObjectPropertyScopeGlobal,
    mElement: kAudioObjectPropertyElementMain
  )
  var v = id
  AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &v)
}

func findBuiltinSpeaker() -> AudioDeviceID {
  var addr = AudioObjectPropertyAddress(
    mSelector: kAudioHardwarePropertyDevices,
    mScope: kAudioObjectPropertyScopeGlobal,
    mElement: kAudioObjectPropertyElementMain
  )
  var propSize: UInt32 = 0
  AudioObjectGetPropertyDataSize(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &propSize)
  let count = Int(propSize) / MemoryLayout<AudioDeviceID>.size
  var devices = [AudioDeviceID](repeating: 0, count: count)
  AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &propSize, &devices)
  for d in devices {
    var outAddr = AudioObjectPropertyAddress(
      mSelector: kAudioDevicePropertyStreams,
      mScope: kAudioDevicePropertyScopeOutput,
      mElement: kAudioObjectPropertyElementMain
    )
    var outSize: UInt32 = 0
    AudioObjectGetPropertyDataSize(d, &outAddr, 0, nil, &outSize)
    if outSize == 0 { continue }
    var transAddr = AudioObjectPropertyAddress(
      mSelector: kAudioDevicePropertyTransportType,
      mScope: kAudioObjectPropertyScopeGlobal,
      mElement: kAudioObjectPropertyElementMain
    )
    var transport: UInt32 = 0
    var tSize = UInt32(MemoryLayout<UInt32>.size)
    AudioObjectGetPropertyData(d, &transAddr, 0, nil, &tSize, &transport)
    if transport == kAudioDeviceTransportTypeBuiltIn {
      return d
    }
  }
  return 0
}

let orig = getDefaultOutput()
if orig == 0 { exit(0) }

let sem = DispatchSemaphore(value: 0)
var ok = false
DispatchQueue.global().async {
  var procID: AudioDeviceIOProcID?
  let st = AudioDeviceCreateIOProcID(orig, { _,_,_,_,_,_,_ in noErr }, nil, &procID)
  if let p = procID { AudioDeviceDestroyIOProcID(orig, p) }
  ok = (st == noErr)
  sem.signal()
}

if sem.wait(timeout: .now() + 1.5) == .timedOut || !ok {
  let spk = findBuiltinSpeaker()
  if spk != 0 && spk != orig {
    setDefaultOutput(spk)
    print("\(orig):\(spk)")
  }
}
' 2>/dev/null | tail -n 1 || true
}

restore_audio() {
  local orig_id="$1"
  [[ -n "$orig_id" ]] || return 0
  swift -e "
import CoreAudio
var addr = AudioObjectPropertyAddress(
  mSelector: kAudioHardwarePropertyDefaultOutputDevice,
  mScope: kAudioObjectPropertyScopeGlobal,
  mElement: kAudioObjectPropertyElementMain
)
var v: AudioDeviceID = $orig_id
AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &v)
" >/dev/null 2>&1 || true
}

cmd_setup() {
  require_tools
  echo "[emulator] Accepting emulator license..."
  "$EMU_BIN" -license accept >/dev/null

  if ! "$EMU_BIN" -imageList -deviceType phone -downloaded true 2>/dev/null | grep -Fq "$EMU_OS_VERSION"; then
    echo "[emulator] Downloading image: $EMU_OS_VERSION ..."
    "$EMU_BIN" -install -deviceType phone -osVersion "$EMU_OS_VERSION" -imageRoot "$EMU_IMAGE_ROOT"
  else
    echo "[emulator] Image already downloaded: $EMU_OS_VERSION"
  fi

  if ! "$EMU_BIN" -list 2>/dev/null | grep -Fxq "$EMU_NAME"; then
    echo "[emulator] Creating instance '$EMU_NAME' ($EMU_PROFILE, ${EMU_MEMORY_GB}GB RAM, ${EMU_STORAGE_GB}GB disk)..."
    "$EMU_BIN" -create "$EMU_NAME" \
      -deviceType phone \
      -osVersion "$EMU_OS_VERSION" \
      -imageRoot "$EMU_IMAGE_ROOT" \
      -screenProfile "$EMU_PROFILE" \
      -memory "$EMU_MEMORY_GB" \
      -storage "$EMU_STORAGE_GB" \
      -hotBoot false
  else
    echo "[emulator] Instance already exists: $EMU_NAME"
  fi
}

cmd_start() {
  require_tools
  local extra_args=()
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-window) extra_args+=(-noWindow) ;;
      *) echo "Unknown flag for start: $1" >&2; exit 1 ;;
    esac
    shift
  done

  if ! "$EMU_BIN" -list 2>/dev/null | grep -Fxq "$EMU_NAME"; then
    echo "[emulator] Instance '$EMU_NAME' not found; running setup first..."
    cmd_setup
  fi

  if pgrep -f "Emulator -start $EMU_NAME" >/dev/null 2>&1; then
    echo "[emulator] '$EMU_NAME' is already running."
    local existing
    existing="$(ensure_emu_connected || true)"
    [[ -n "$existing" ]] && echo "[emulator] Connected target: $existing"
    return 0
  fi

  local kernel_log="$EMU_INSTANCE_PATH/$EMU_NAME/Log/kernel.log"
  mkdir -p "$(dirname "$kernel_log")"
  : > "$kernel_log"

  local audio_pair orig_audio=""
  audio_pair="$(probe_and_switch_audio)"
  if [[ -n "$audio_pair" ]]; then
    orig_audio="${audio_pair%%:*}"
    echo "[emulator] Default CoreAudio device ($orig_audio) blocks QEMU init; temporarily switching to built-in speakers."
  fi

  cleanup_audio() {
    if [[ -n "${orig_audio:-}" ]]; then
      restore_audio "$orig_audio"
      orig_audio=""
    fi
  }
  trap cleanup_audio EXIT

  echo "[emulator] Starting '$EMU_NAME' (coldboot)..."
  nohup "$EMU_BIN" \
    -start "$EMU_NAME" \
    -instancePath "$EMU_INSTANCE_PATH" \
    -imageRoot "$EMU_IMAGE_ROOT" \
    -bootMode coldboot \
    ${extra_args[@]+"${extra_args[@]}"} \
    >/tmp/spektralab-emulator.out 2>&1 </dev/null &

  local target=""
  for _ in $(seq 1 90); do
    if [[ -n "$orig_audio" && -s "$kernel_log" ]]; then
      restore_audio "$orig_audio"
      echo "[emulator] Kernel active; restored default CoreAudio output device ($orig_audio)."
      orig_audio=""
    fi
    target="$(find_emu_target)"
    if [[ -z "$target" ]] && lsof -nP -iTCP:"$EMU_PORT" -sTCP:LISTEN >/dev/null 2>&1; then
      "$HDC_BIN" tconn "127.0.0.1:$EMU_PORT" >/dev/null 2>&1 || true
      target="$(find_emu_target)"
    fi
    if [[ -n "$target" ]]; then
      local boot
      boot="$("$HDC_BIN" -t "$target" shell param get bootevent.boot.completed 2>/dev/null | tr -d '[:space:]' || true)"
      if [[ "$boot" == "true" ]]; then
        echo "[emulator] Ready: $target"
        return 0
      fi
    fi
    sleep 2
  done

  echo "Error: Timed out waiting for emulator '$EMU_NAME' to finish booting." >&2
  tail -n 20 /tmp/spektralab-emulator.out 2>/dev/null || true
  exit 1
}

cmd_stop() {
  require_tools
  echo "[emulator] Stopping '$EMU_NAME'..."
  "$EMU_BIN" -stop "$EMU_NAME" 2>&1 || true
  for _ in $(seq 1 30); do
    if ! pgrep -f "Emulator -start $EMU_NAME" >/dev/null 2>&1; then
      echo "[emulator] Stopped."
      return 0
    fi
    sleep 1
  done
  pkill -f "Emulator -start $EMU_NAME" 2>/dev/null || true
  echo "[emulator] Force stopped."
}

cmd_status() {
  require_tools
  echo "=== Emulator Process ==="
  pgrep -fl "Emulator -start $EMU_NAME" || echo "(not running)"
  echo "=== HDC Targets ==="
  "$HDC_BIN" list targets 2>&1 || true
  local target
  target="$(find_emu_target)"
  if [[ -n "$target" ]]; then
    echo "=== Guest Info ($target) ==="
    echo "API:  $("$HDC_BIN" -t "$target" shell param get const.ohos.apiversion 2>/dev/null | tr -d '\r')"
    echo "ABI:  $("$HDC_BIN" -t "$target" shell param get const.product.cpu.abilist 2>/dev/null | tr -d '\r')"
    echo "OS:   $("$HDC_BIN" -t "$target" shell param get const.ohos.fullname 2>/dev/null | tr -d '\r')"
    echo "App:  $("$HDC_BIN" -t "$target" shell "ps -ef | grep $BUNDLE_NAME | grep -v grep" 2>/dev/null || echo '(not running)')"
  fi
}

cmd_build() {
  [[ -x "$HVIGOR_BIN" ]] || { echo "Error: hvigorw not found at $HVIGOR_BIN" >&2; exit 1; }
  echo "[emulator] Building debug signed HAP..."
  (
    cd "$ROOT_DIR"
    export PATH="$NODE_BIN_DIR:$(dirname "$HVIGOR_BIN"):$(dirname "$HDC_BIN"):$PATH"
    export DEVECO_SDK_HOME="$SDK_HOME"
    "$HVIGOR_BIN" assembleHap --mode module -p product=default -p buildMode=debug --no-daemon
  )
  [[ -s "$HAP_PATH" ]] || { echo "Error: Built HAP not found at $HAP_PATH" >&2; exit 1; }
  echo "[emulator] HAP ready: $HAP_PATH"
}

cmd_run() {
  require_tools
  local do_build=1
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-build) do_build=0 ;;
      *) echo "Unknown flag for run: $1" >&2; exit 1 ;;
    esac
    shift
  done

  [[ "$do_build" -eq 1 ]] && cmd_build
  [[ -s "$HAP_PATH" ]] || { echo "Error: HAP missing at $HAP_PATH; run without --no-build." >&2; exit 1; }

  local target
  target="$(ensure_emu_connected)"
  echo "[emulator] Installing onto $target ..."
  "$HDC_BIN" -t "$target" install -r "$HAP_PATH"
  echo "[emulator] Launching $BUNDLE_NAME / $ABILITY_NAME ..."
  "$HDC_BIN" -t "$target" shell aa force-stop "$BUNDLE_NAME" >/dev/null 2>&1 || true
  "$HDC_BIN" -t "$target" shell aa start -a "$ABILITY_NAME" -b "$BUNDLE_NAME"
  sleep 3
  echo "[emulator] App process:"
  "$HDC_BIN" -t "$target" shell "ps -ef | grep $BUNDLE_NAME | grep -v grep" || {
    echo "Warning: Process not detected; check './scripts/emulator.sh logs --hilog'" >&2
    exit 1
  }
}

cmd_screenshot() {
  require_tools
  local target out_path remote_tmp
  target="$(ensure_emu_connected)"
  out_path="${1:-$ROOT_DIR/dev/emulator/screenshots/emu-$(date +%Y%m%d-%H%M%S).jpeg}"
  mkdir -p "$(dirname "$out_path")"
  remote_tmp="/data/local/tmp/spektralab_shot.jpeg"
  "$HDC_BIN" -t "$target" shell "snapshot_display -f $remote_tmp" >/dev/null
  "$HDC_BIN" -t "$target" file recv "$remote_tmp" "$out_path" >/dev/null
  echo "$out_path"
}

cmd_push_photos() {
  require_tools
  local target files=()
  target="$(ensure_emu_connected)"
  if [[ $# -gt 0 ]]; then
    files=("$@")
  else
    files=(
      "$ROOT_DIR/entry/src/main/resources/rawfile/home/gold-200-portra-endura.jpg"
      "$ROOT_DIR/entry/src/main/resources/rawfile/home/portra-160-supra-endura.jpg"
      "$ROOT_DIR/entry/src/main/resources/rawfile/home/ektar-100-endura-premier.jpg"
      "$ROOT_DIR/entry/src/main/resources/rawfile/home/hp5-plus-multigrade.jpg"
    )
  fi
  for f in "${files[@]}"; do
    [[ -f "$f" ]] || { echo "Error: File not found: $f" >&2; exit 1; }
    local base
    base="$(basename "$f")"
    "$HDC_BIN" -t "$target" file send "$f" "$DOWNLOAD_DIR/$base"
  done
  echo "[emulator] Pushed ${#files[@]} photo(s) to $DOWNLOAD_DIR (open via 导入 -> 从文件选择 -> 浏览 -> 我的手机 -> Download)."
}

cmd_logs() {
  require_tools
  local target
  target="$(ensure_emu_connected)"
  if [[ "${1:-}" == "--hilog" ]]; then
    "$HDC_BIN" -t "$target" shell "hilog -x | grep -iE 'spektralab|libspektralab|EntryAbility' | tail -n 80"
  else
    "$HDC_BIN" -t "$target" shell "cat $APP_LOG_PATH 2>/dev/null || echo '(spektralab.log not created yet)'"
  fi
}

cmd="${1:-help}"
shift || true
case "$cmd" in
  setup) cmd_setup "$@" ;;
  start) cmd_start "$@" ;;
  stop) cmd_stop "$@" ;;
  status) cmd_status "$@" ;;
  build) cmd_build "$@" ;;
  run) cmd_run "$@" ;;
  test-editor)
    target="$(ensure_emu_connected)"
    PATH="$(dirname "$HDC_BIN"):$PATH" uv run --no-project --with pillow python \
      "$ROOT_DIR/scripts/test-emulator-editor.py" "$target" "$@"
    ;;
  screenshot) cmd_screenshot "$@" ;;
  push-photos) cmd_push_photos "$@" ;;
  logs) cmd_logs "$@" ;;
  help|-h|--help) usage ;;
  *) echo "Unknown command: $cmd" >&2; usage; exit 1 ;;
esac
