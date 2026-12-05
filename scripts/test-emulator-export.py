"""Exercise the production picker, editor, system save action and album on a phone or emulator."""
import argparse
import hashlib
from contextlib import contextmanager
import shutil
import json
from pathlib import Path
import re
import shlex
import subprocess
import sys
import threading
import time
import uuid
from PIL import Image, ImageChops, ImageStat


def hdc(*args):
    value = subprocess.check_output(["hdc", "-t", args_cli.target, *args], text=True, timeout=120)
    if "[Fail]" in value or "[FAIL]" in value:
        raise RuntimeError(value)
    return value


def shell(*args):
    return hdc("shell", shlex.join(map(str, args)))


def nodes(tree):
    yield tree["attributes"]
    for child in tree.get("children", []):
        yield from nodes(child)


def visible_nodes():
    for attempt in range(3):
        dumped = shell("uitest", "dumpLayout", "-p", remote_layout)
        if "success" in dumped.lower() or remote_layout in dumped:
            transfer = hdc("file", "recv", remote_layout, str(layout))
            if "FileTransfer finish" in transfer:
                try:
                    tree = json.loads(layout.read_text())
                    return [a for a in nodes(tree) if a.get("visible") == "true"]
                except json.JSONDecodeError:
                    pass
        time.sleep(.3)
    raise RuntimeError(f"no valid UI layout after three snapshots: {dumped}")


def find(label, index=0, timeout=20):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        visible = visible_nodes()
        if label == "20 张可保存" and any(a.get("text") in {"部分照片导出完成", "导出完成"} for a in visible):
            raise RuntimeError("staging ended before save: " + str([a["text"] for a in visible if "失败" in a.get("text", "")]))
        if label == "20 张可保存":
            counts = [a["text"] for a in visible if re.fullmatch(r"\d+ 张可保存", a.get("text",""))]
            if counts and label not in counts:
                raise RuntimeError(f"only {counts} staged for this batch")
        options = [a for a in visible if label in [a.get("id"), a.get("text"), a.get("type")]]
        if len(options) > index:
            return options[index]
        time.sleep(.25)
    raise RuntimeError(f"missing control {label}, inspect {layout}")


def tap(label, index=0):
    print("点击", label, index, flush=True)
    left, top, right, bottom = map(int, re.findall(r"-?\d+", find(label, index)["bounds"]))
    if right <= left or bottom <= top or left < 0 or top < 0:
        raise ValueError(f"{label} outside screen: {(left,top,right,bottom)}")
    shell("uitest", "uiInput", "click", (left + right) // 2, (top + bottom) // 2)
    time.sleep(.4)


@contextmanager
def record_memory():
    stop = threading.Event()
    sampled = threading.Event()
    pid = shell("pidof", "app.spektralab.musher").strip()
    if not pid.isdigit():
        raise RuntimeError("missing app process before export")

    def sample():
        peak_kib = -1
        with (run / "memory.jsonl").open("x") as log:
            while not stop.is_set():
                row = {"time": time.time(), "pid": pid}
                try:
                    row["pid"] = shell("pidof", "app.spektralab.musher").strip()
                    dump = shell("hidumper", "--mem", row["pid"])
                    total = re.search(r"^\s*Total\s+(\d+)\s+\d+", dump, re.MULTILINE)
                    if total:
                        row["pss_kib"] = int(total[1])
                        if row["pss_kib"] > peak_kib:
                            peak_kib = row["pss_kib"]
                            (run / "memory-peak.txt").write_text(dump)
                    else:
                        row["error"] = "missing Total PSS"
                except (OSError, subprocess.SubprocessError, RuntimeError) as error:
                    row["error"] = str(error)
                row["end_time"] = time.time()
                log.write(json.dumps(row) + "\n")
                log.flush()
                sampled.set()
                stop.wait(0.5)
    thread = threading.Thread(target=sample)
    thread.start()
    try:
        if not sampled.wait(10):
            raise RuntimeError("missing pre-export memory sample")
        yield
        sampled.clear()
        if not sampled.wait(10):
            raise RuntimeError("missing post-export memory sample")
    finally:
        stop.set()
        thread.join()


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("target", help="explicit online HDC target")
parser.add_argument("--hap", type=Path, help="install this signed candidate before testing and record its digest")
parser.add_argument("--heif", action="store_true", help="test single-image HEIF on a supported phone")
parser.add_argument("run", type=Path, help="new evidence directory")
modes = parser.add_mutually_exclusive_group()
parser.add_argument("--max-pss-bytes", type=int, help="fail a complete batch if sampled PSS exceeds this byte budget")
parser.add_argument("--reuse-inputs", type=Path, help="reuse a previous test fixture directory already in device Download")
parser.add_argument("--large-jpg", action="store_true", help="use full-resolution 18–24 MP JPEG fixtures")
parser.add_argument("--mixed", type=Path, metavar="RAW_DIR", help="seven RAW fixtures for a phone GPU batch")
modes.add_argument("--single", action="store_true", help="rotate one image and save a PNG")
modes.add_argument("--interrupt", choices=["stop", "restart", "dismiss"], help="use the delay probe installed on the emulator")
args_cli = parser.parse_args()
if args_cli.mixed and (args_cli.single or args_cli.interrupt in {"stop", "restart"}):
    parser.error("--mixed supports full export or --interrupt dismiss")
if args_cli.heif and not args_cli.single:
    parser.error("--heif requires --single")
if not (args_cli.single or args_cli.mixed) and not re.fullmatch(r"127\.0\.0\.1:\d+", args_cli.target):
    parser.error("select the phone emulator's loopback endpoint")
root = Path(__file__).resolve().parents[1]
run = args_cli.run.resolve()
run.mkdir(parents=True, exist_ok=False)
if args_cli.hap:
    result = hdc("install", "-r", str(args_cli.hap.resolve()))
    if "install bundle successfully" not in result:
        raise RuntimeError(result)
    (run / "installed.json").write_text(json.dumps({
        "target": args_cli.target, "hap_sha256": hashlib.sha256(args_cli.hap.read_bytes()).hexdigest(),
        "system": shell("param", "get", "const.product.software.version").strip(),
    }, indent=2))
tag = args_cli.reuse_inputs.name if args_cli.reuse_inputs else "spek" + uuid.uuid4().hex[:8]
if not re.fullmatch(r"spek[0-9a-f]{8}", tag):
    parser.error("expected a generated fixture directory")
layout = run / "layout.json"
remote_layout = f"/data/local/tmp/{tag}.json"
folder = "/storage/media/100/local/files/Docs/Download/" + tag
fixtures = run / tag
fixtures.mkdir()
names = run / "names.txt"
widths = {}
suffix = "_kodakGold200_portraEndura" if args_cli.mixed else "_SpektraLab"
with Image.open(root / "entry/src/main/resources/rawfile/home/gold-200-portra-endura.jpg") as src:
    extension = "heic" if args_cli.heif else "png" if args_cli.single else "jpg"
    for idx in range(1 if args_cli.single else 13 if args_cli.mixed else 20):
        width = (5208 + idx * 44) if args_cli.large_jpg else (720 + idx * 18)
        stem = f"{tag}-{idx:02}"
        local = fixtures / (stem + ".jpg")
        src.resize((width, width * 2 // 3)).save(local)
        widths[stem + suffix + "." + extension] = width
if args_cli.mixed:
    raw_files = sorted(p for p in args_cli.mixed.iterdir() if p.suffix.lower() in {".dng", ".nef", ".arw", ".cr2", ".raf", ".orf", ".rw2", ".pef"})
    if len(raw_files) != 7:
        parser.error("--mixed requires seven RAW files")
    source_records = []
    for idx, src in enumerate(raw_files, 13):
        stem = f"{tag}-{idx:02}"
        shutil.copyfile(src, fixtures / (stem + src.suffix))
        widths[stem + suffix + ".jpg"] = None
        source_records.append({"file":src.name, "sha256":hashlib.sha256(src.read_bytes()).hexdigest()})
    (run / "raw-inputs.json").write_text(json.dumps(source_records, indent=2))
if args_cli.reuse_inputs:
    for fixture in fixtures.iterdir():
        original = args_cli.reuse_inputs / fixture.name
        if not original.is_file() or hashlib.sha256(original.read_bytes()).digest() != hashlib.sha256(fixture.read_bytes()).digest():
            raise ValueError(f"fixture differs from recorded input: {fixture.name}")
        size = shell("stat", "-c", "%s", folder + "/" + fixture.name).strip()
        if size != str(fixture.stat().st_size):
            raise ValueError(f"device fixture size mismatch: {fixture.name}")
else:
    sent = hdc("file", "send", str(fixtures), folder)
    if "FileTransfer finish" not in sent or f"File count = {len(widths)}," not in sent:
        raise RuntimeError("incomplete fixture transfer: " + sent)
names.write_text("\n".join(widths) + "\n")
album = [sys.executable, str(root / "scripts/check-album-images.py")]
args = [args_cli.target, str(names), str(run / "album")]
subprocess.run(album + ["before"] + args, check=True)
def verify_checkpoint(count):
    checkpoint_dir = run / "checkpoint"
    checkpoint_dir.mkdir()
    shutil.copy(run / "album/before.json", checkpoint_dir / "before.json")
    subprocess.run(album + ["verify", args_cli.target, str(names), str(checkpoint_dir),
                            "--expected-total", str(count)], check=True)


def relaunch():
    shell("aa", "force-stop", "app.spektralab.musher")
    shell("aa", "start", "-a", "EntryAbility", "-b", "app.spektralab.musher")


def save_batch():
    for label in ["导入", "从文件选择", "浏览", "我的手机", "Download", tag]:
        tap(label)
    if not args_cli.target.startswith("127.0.0.1:"):
        first = next(a["text"] for a in visible_nodes() if a.get("text", "").startswith(tag + "-"))
        tap(first)
        tap("全选")
        find("已选 20/20")
        tap("完成")
        recipe = ["整组", "Kodak Gold 200"]
    else:
        for label in ["top_menu", "多选", "全选"]:
            tap(label)
        find("已选择 20 项")
        tap("top_menu", 1)
        recipe = ["整组", "Kodak Gold 200"] if args_cli.mixed else ["整组", "边框", "Kodak 400UC"]
    for label in recipe:
        tap(label)

def stage_batch():
    tap("导出 (20)")
    find("20 张可保存", timeout=600)
    tap("高质量")

relaunch()
for label in ["导入", "设置", "快速", "HEIF" if args_cli.heif else "PNG" if args_cli.single else "JPEG"]:
    if label == "HEIF" and find(label).get("enabled") != "true":
        raise RuntimeError("device does not support HEIF encoding")
    tap(label)
find("保留颗粒与眩光质感，显著缩短导出耗时")
relaunch()
tap("导入")
tap("设置")
find("保留颗粒与眩光质感，显著缩短导出耗时")
tap("高质量")
tap("返回")
if args_cli.single:
    for label in ["导入", "从文件选择", "浏览", "我的手机", "Download", tag, tag + "-00.jpg"]:
        tap(label)
    if any(a.get("text") == "已选 1/20" for a in visible_nodes()):
        tap("完成")
    for label in ["photo-crop-action", "右转", "取消", "photo-crop-action", "右转", "应用", "SaveButton"]:
        tap(label)
    find("已保存到相册")
    subprocess.run(album + ["verify"] + args, check=True)
    [record] = json.loads((run / "album/verified.json").read_text())
    if args_cli.heif:
        from pillow_heif import register_heif_opener
        register_heif_opener()
    with Image.open(run / "album" / (record["uri"].split("/")[4] + "." + extension)) as img:
        if img.size != (480, 720):
            raise ValueError(f"expected one 90-degree rotation, got {img.size}")
        with Image.open(local) as original:
            expected = original.transpose(Image.Transpose.ROTATE_270).resize((80, 120)).convert("RGB")
        actual = img.resize(expected.size).convert("RGB")
        if max(ImageStat.Stat(ImageChops.difference(expected, actual)).mean) > 5:
            raise ValueError("decoded pixels differ from clockwise reference")
    tap("导入")
    tap("设置")
    tap("JPEG")
    tap("返回")
    print(f"PASS persisted format, cancelled rotation and correctly rotated {extension} pixels")
    sys.exit(0)
save_batch()
with record_memory():
    stage_batch()
    tap("SaveButton")
    if args_cli.interrupt:
        if args_cli.mixed:
            deadline = time.monotonic() + 300
            while time.monotonic() < deadline:
                if any(re.fullmatch(r"已保存 ([1-9]|1[0-8]) 张到相册", a.get("text", "")) for a in visible_nodes()):
                    break
            else:
                raise RuntimeError("no partially saved batch observed")
        else:
            find("已保存 9 张到相册")
        (run / "before-interrupt.json").write_bytes(layout.read_bytes())
        if args_cli.interrupt == "restart":
            shell("aa", "force-stop", "app.spektralab.musher")
            verify_checkpoint(9)
            shell("aa", "start", "-a", "EntryAbility", "-b", "app.spektralab.musher")
            save_batch()
            stage_batch()
            tap("SaveButton")
        else:
            tap("停止导出")
            find("导出已停止")
            counts = [m[1] for a in visible_nodes() if
                      (m := re.fullmatch(r"已保存 (\d+) 张到相册，其余照片未导出。", a.get("text", "")))]
            if len(counts) != 1 or not 0 < int(counts[0]) < 20 or (not args_cli.mixed and counts != ["9"]):
                raise ValueError(f"unexpected cancellation summary: {counts}")
            (run / "stopped.json").write_bytes(layout.read_bytes())
            if args_cli.interrupt == "dismiss":
                tap("完成")
                find("导出 (20)")
                subprocess.run(album + ["verify"] + args + ["--expected-total", counts[0]], check=True)
                print("PASS stopped batch leaves exactly the reported complete images in the album")
                sys.exit(0)
            verify_checkpoint(int(counts[0]))
            tap("继续导出")
            find(f"{20 - int(counts[0])} 张可保存", timeout=600)
            tap("SaveButton")
    find("已保存 20 张到相册。", timeout=600 if args_cli.mixed else 120)
subprocess.run(album + ["verify"] + args, check=True)
records = json.loads((run / "album/verified.json").read_text())
checkpoint = run / "checkpoint/verified.json"
if checkpoint.exists():
    final = {item["uri"]: item["sha256"] for item in records}
    for item in json.loads(checkpoint.read_text()):
        if final.get(item["uri"]) != item["sha256"]:
            raise ValueError(f"completed image changed after recovery: {item['uri']}")
for item in records:
    asset = run / "album" / (item["uri"].split("/")[4] + ".jpg")
    with Image.open(asset) as output:
        width = widths[item["name"]]
        if args_cli.mixed:
            if min(output.size) <= 0 or (width and output.width != width):
                raise ValueError(f"invalid dimensions for {item['name']}: {output.size}")
            continue
        if output.width != width or abs(output.height - width * 798 / 880) > 1:
            raise ValueError(f"{item['name']}: wrong output dimensions {output.size}")
print("PASS 20 selected inputs through file picker, verified album outputs")
if args_cli.max_pss_bytes is not None:
    rows = [json.loads(line) for line in (run / "memory.jsonl").read_text().splitlines()]
    if len(rows) < 2 or any("pss_kib" not in row for row in rows):
        raise ValueError("incomplete PSS coverage")
    peak_bytes = max(row["pss_kib"] for row in rows) * 1024
    if peak_bytes > args_cli.max_pss_bytes:
        raise ValueError(f"peak sampled PSS {peak_bytes} bytes exceeds {args_cli.max_pss_bytes}")
    print(f"PASS sampled PSS {peak_bytes} bytes within {args_cli.max_pss_bytes}")

