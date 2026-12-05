"""Run against a dedicated Chinese-language emulator with the candidate installed."""
import argparse
import json
import re
import shlex
import shutil
import subprocess
import tempfile
import time
import uuid
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--expect-probe-rejection", action="store_true", help="MoltenVK precision probe fails on this emulator")
parser.add_argument("--library-only", action="store_true", help="run just preview gestures and material order persistence")
parser.add_argument("--album-samples", action="store_true", help="exercise multi-select with two images already in the emulator album")
parser.add_argument("target")
parser.add_argument("evidence", type=Path)
args = parser.parse_args()
if not __debug__:
    parser.error("tests require Python assertions")
if not re.fullmatch(r"127\.0\.0\.1:\d+", args.target):
    parser.error("requires a loopback emulator")
args.evidence.mkdir(parents=True, exist_ok=False)
tag = "editor-" + uuid.uuid4().hex[:8]
bundle = "app.spektralab.musher"
root = Path(__file__).resolve().parents[1]
step = 0


def hdc(*cmd):
    out = subprocess.check_output(["hdc", "-t", args.target, *cmd], text=True, timeout=40)
    if "[fail]" in out.lower():
        raise RuntimeError(out)
    return out


def shell(*cmd):
    return hdc("shell", shlex.join(map(str, cmd)))


def flatten(tree):
    yield tree["attributes"]
    for child in tree.get("children", []):
        yield from flatten(child)


def snapshot():
    remote = "/data/local/tmp/" + tag + ".json"
    if remote not in shell("uitest", "dumpLayout", "-p", remote):
        raise RuntimeError("layout dump failed")
    path = args.evidence / "latest.json"
    if "FileTransfer finish" not in hdc("file", "recv", remote, str(path)):
        raise RuntimeError("layout transfer failed")
    return [a for a in flatten(json.loads(path.read_text())) if a.get("visible") == "true"]


def find(label, index=0, **expected):
    global step
    deadline = time.monotonic() + 15
    while time.monotonic() < deadline:
        matches = [a for a in snapshot() if label in (a.get("id"), a.get("text"), a.get("description"), a.get("type"))]
        if len(matches) > index and all(matches[index].get(k) == v for k, v in expected.items()):
            step += 1
            shutil.copyfile(args.evidence / "latest.json", args.evidence / f"{step:03}.json")
            print(step, label, expected, flush=True)
            return matches[index]
        time.sleep(.2)
    raise RuntimeError(f"missing {label!r} {expected}, inspect {args.evidence}/latest.json")


def click(a):
    x, y, r, b = map(int, re.findall(r"-?\d+", a["bounds"]))
    shell("uitest", "uiInput", "click", (x+r)//2, (y+b)//2)
    time.sleep(.35)


def tap(label, index=0):
    click(find(label, index))


def preview(name):
    images = [a for a in snapshot() if a.get("type") == "Image"]
    boxes = [tuple(map(int, re.findall(r"-?\d+", a["bounds"]))) for a in images]
    x, y, r, b = max(boxes, key=lambda box: (box[2]-box[0])*(box[3]-box[1]))
    region = ((3*x+r)//4, (3*y+b)//4, (x+3*r)//4, (y+3*b)//4)
    return screenshot(name, region).resize((96, 96))


def screenshot(name, region):
    remote = "/data/local/tmp/" + tag + "-" + name + ".jpeg"
    shell("snapshot_display", "-f", remote)
    path = args.evidence / (name + ".jpeg")
    assert "FileTransfer finish" in hdc("file", "recv", remote, str(path))
    with Image.open(path) as shot:
        return shot.crop(region).convert("RGB")


def restart():
    shell("aa", "force-stop", bundle)
    assert "start ability successfully" in shell("aa", "start", "-a", "EntryAbility", "-b", bundle)
    find("top-wordmark")
    for node in snapshot():
        if node.get("text") == "知道了":
            click(node)
            break


def open_settings():
    tap("导入")
    tap("设置")


def center(node):
    x, y, r, b = map(int, re.findall(r"-?\d+", node["bounds"]))
    return (x+r)//2, (y+b)//2


def material_library():
    folder = tag + "-library"
    image_name = "ektar-100-vision-2393.jpg"
    dest = "/storage/media/100/local/files/Docs/Download/" + folder
    source = root / "entry/src/main/resources/rawfile/home" / image_name
    with tempfile.TemporaryDirectory() as tmp:
        fixtures = Path(tmp) / folder
        fixtures.mkdir()
        shutil.copy(source, fixtures)
        assert "File count = 1," in hdc("file", "send", str(fixtures), dest)

    def open_photo():
        restart()
        for label in ["导入", "从文件选择", "浏览", "我的手机", "Download", folder, image_name]:
            tap(label)
        find("photo-crop-action")

    def rows():
        nodes = [a for a in snapshot() if a["id"].startswith("material-row-")]
        return sorted(nodes, key=lambda a: center(a)[1])

    def drag(first, second):
        shell("uinput", "-T", "-g", *center(first), *center(second), 900, 1800)
        time.sleep(.5)

    open_photo()
    tap("边框")
    tap("Kodak 400UC")
    find("border-current-name", text="Kodak 400UC")
    # Compare a fixed viewport crop across zoom, hold-original and release.
    rect = find("photo-crop-action")
    images = [n for n in snapshot() if n["type"] == "Image" and center(n)[1] < center(rect)[1]]
    def area(n):
        x, y, r, b = map(int, re.findall(r"-?\d+", n["bounds"]))
        return (r-x)*(b-y)
    stage = max(images, key=area)
    cx, cy = center(stage)
    def screen(name):
        return screenshot(name, (cx-100, cy-100, cx+100, cy+100))

    def difference(a, b):
        return max(ImageStat.Stat(ImageChops.difference(a, b)).mean)
    base = screen("framed")
    shell("uitest", "uiInput", "doubleClick", cx, cy)
    time.sleep(.4)
    assert difference(base, screen("zoomed")) > 3
    shell("uitest", "uiInput", "doubleClick", cx, cy)
    time.sleep(.4)
    assert difference(base, screen("zoom-reset")) < 2
    shell("uinput", "-T", "-d", cx, cy)
    try:
        time.sleep(.8)
        assert difference(base, screen("original")) > 2
    finally:
        shell("uinput", "-T", "-u", cx, cy)
    time.sleep(.4)
    assert difference(base, screen("released")) < 2
    tap("胶片")
    tap("material-dock-handle")
    initial = rows()
    assert len(initial) >= 2
    original = [a["id"] for a in initial[:2]]
    drag(*initial[:2])
    assert [a["id"] for a in rows()[:2]] == original[::-1]
    open_photo()
    tap("material-dock-handle")
    restored = rows()[:2]
    assert [a["id"] for a in restored] == original[::-1]
    drag(*restored)
    assert [a["id"] for a in rows()[:2]] == original
    print("PASS preview gestures and material order after restart", flush=True)


def picker_and_settings():
    restart()
    tap("冲印同款")
    find("选择原图")
    find("最多 20 张")
    find("搭配：Kodak Ektar 100 × Vision Premier 2393")
    if args.album_samples:
        tap("Selector_0")
        tap("Selector_1")
        find("导入 (2)")
        tap("Is_Selector_0")
        find("已选 1 张")
        tap("Is_Selector_1")
        find("导入", enabled="false")
    tap("RAW")
    tap("全部")
    tap("取消")
    open_settings()
    tap("快速")
    find("保留颗粒与眩光质感，显著缩短导出耗时")
    restart()
    open_settings()
    find("保留颗粒与眩光质感，显著缩短导出耗时")
    tap("高质量")
    find("原画质无损冲印，适合保存原片与后期")
    tap("更新日志")
    tap("2.0.0")
    find("冲印提速与导出画质选项")
    tap("知道了")
    version = next(a for a in snapshot() if re.fullmatch(r"版本 [0-9.]+", a.get("text", "")))
    x, y, r, b = map(int, re.findall(r"-?\d+", version["bounds"]))
    for _ in range(5):
        shell("uitest", "uiInput", "click", (x+r)//2, (y+b)//2)
    find("credits-scene")
    shell("uitest", "uiInput", "keyEvent", "Back")
    tap("反馈问题")
    find("打开邮件", enabled="false")
    find("添加截图", enabled="true")
    tap("返回")
    tap("返回")


def batch_editor():
    with tempfile.TemporaryDirectory() as tmp:
        inputs = Path(tmp) / tag
        inputs.mkdir()
        homes = root / "entry/src/main/resources/rawfile/home"
        for name in ["ektar-100-vision-2393.jpg", "gold-200-portra-endura.jpg"]:
            shutil.copy(homes / name, inputs)
        dest = "/storage/media/100/local/files/Docs/Download/" + tag
        assert "File count = 2," in hdc("file", "send", str(inputs), dest)

    for label in ["导入", "从文件选择", "浏览", "我的手机", "Download", tag, "top_menu", "多选", "全选"]:
        tap(label)
    find("已选择 2 项")
    tap("top_menu", 1)
    find("01 / 02")
    tap("photo-crop-action")
    tap("比例  自由")
    tap("3:2")
    tap("右转")
    find("比例  2:3")
    tap("应用")
    tap("photo-crop-action")
    find("比例  2:3")
    tap("取消")
    tap("整组")
    tap("边框")
    tap("Kodak 400UC")
    find("border-current-name", text="Kodak 400UC")
    tap("filmstrip-tile-1")
    find("02 / 02")
    find("border-current-name", text="Kodak 400UC")
    tap("单张")
    tap("调整")
    # The scope toast temporarily reduces the stage height.
    deadline = time.monotonic() + 8
    while any("已切换为单张" in a.get("text", "") for a in snapshot()):
        if time.monotonic() >= deadline:
            raise RuntimeError("scope toast did not close")
    before = preview("before")
    slider = find("adjust-slider-temperature")
    x, y, r, b = map(int, re.findall(r"-?\d+", slider["bounds"]))
    shell("uitest", "uiInput", "swipe", (x+r)//2, (y+b)//2, (x+4*r)//5, (y+b)//2, 500)
    time.sleep(.6)
    after = preview("adjusted")
    assert max(ImageStat.Stat(ImageChops.difference(before, after)).mean) > 2
    value = find("adjust-value-temperature")["text"]
    tap("filmstrip-tile-0")
    baseline = find("adjust-value-temperature")["text"]
    assert value != baseline, (value, baseline)
    tap("filmstrip-tile-1")
    find("adjust-value-temperature", text=value)
    tap("adjust-reset-temperature")
    find("adjust-value-temperature", text=baseline)
    reset = preview("reset")
    assert max(ImageStat.Stat(ImageChops.difference(before, reset)).mean) < 2
    tap("胶片")
    tap("Kodak Gold 200")
    if args.expect_probe_rejection:
        find("冲印失败，请重试或更换材料")
    tap("相纸")
    tap("总览")
    find("印样总览 (2)")
    if args.expect_probe_rejection:
        find("未选胶片", 1)
        log = shell("cat", "/data/app/el2/100/base/" + bundle + "/haps/entry/files/spektralab.log")
        assert "fma residual differs" in log.rsplit("app start", 1)[-1]
    else:
        find("Kodak Gold 200")
    tap("全选")
    find("移出 (2)")
    tap("应用当前设置")
    find("应用到 1 张照片")
    tap("取消")
    tap("取消全选")
    tap("返回编辑")
    # Append a deliberately truncated JPEG to the current group, then switch back
    # to an intact source. The existing crop and composed frame must remain usable.
    bad = tag + "-broken.jpg"
    with tempfile.TemporaryDirectory() as tmp:
        broken = Path(tmp) / bad
        broken.write_bytes(bytes.fromhex("ffd8ffe0"))
        assert "FileTransfer finish" in hdc("file", "send", str(broken), dest + "/" + bad)
    for label in ["导入", "从文件添加照片", "浏览", "我的手机", "Download", tag, bad]:
        tap(label)
    tap("filmstrip-tile-2")
    find("当前照片无法读取，可切换其他照片或移出本组")
    tap("filmstrip-tile-0")
    find("01 / 03")
    tap("边框")
    find("border-current-name", text="Kodak 400UC")
    tap("总览")
    tile = find("contact-tile-2")["hierarchy"]
    [selection] = [a for a in snapshot() if a["type"] == "Button" and a["hierarchy"].startswith(tile + ",")]
    click(selection)
    tap("移出 (1)")
    find("印样总览 (2)")
    tap("返回编辑")
    find("01 / 02")
    tap("应用至同组")
    find("应用第 01 张设置")
    tap("裁切比例")
    tap("应用到 1 张照片")
    tap("总览")
    find("框 · 裁", 1)
    tap("返回编辑")
    print("PASS editor journeys", flush=True)


if not args.library_only:
    picker_and_settings()
    batch_editor()
material_library()
