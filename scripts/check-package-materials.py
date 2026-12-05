"""Check a finished HAP or the entry HAP inside a store APP against its candidate."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import re
from zipfile import ZipFile


def check(hap, source):
    names = hap.namelist()
    if len(names) != len(set(names)):
        raise ValueError("duplicate HAP members")
    raw = "resources/rawfile/"

    def read(path):
        data = hap.read(path)
        if not data:
            raise ValueError(f"empty resource: {path}")
        return data

    library = read("libs/arm64-v8a/libspektralab.so")
    # ELF64 little endian, ET_DYN, AArch64.
    if library[:6] != b"\x7fELF\x02\x01" or library[16:20] != b"\x03\x00\xb7\x00":
        raise ValueError("invalid engine library")
    manifest = read(raw + "engine-files.txt").decode().splitlines()
    actual = {n[len(raw):] for n in names if n.startswith(raw + "engine/") and not n.endswith("/")}
    inventory = (source / "scripts/fixtures/material-assets.sha256").read_text().splitlines()
    expected = {path: checksum for checksum, path in (line.split("  ", 1) for line in inventory)}
    if not actual or manifest != sorted(actual) or actual != {p for p in expected if p.startswith("engine/")}:
        raise ValueError("engine inventory differs from packaged files")
    digest = hashlib.sha256()
    for name in manifest:
        sha = hashlib.sha256(read(raw + name)).hexdigest()
        if sha != expected[name]:
            raise ValueError(f"engine asset changed: {name}")
        digest.update(f"{sha}  {name}\n".encode())
    if digest.hexdigest() != read(raw + "engine-stamp.txt").decode().strip():
        raise ValueError("engine content differs from runtime stamp")

    ets = source / "entry/src/main/ets"
    materials = re.findall(r"\{ id: '([^']+)', token: '[^']+', paper: (true|false)", (ets / "common/MaterialNames.ets").read_text())
    stocks = json.loads(read(raw + "stocks.json"))
    if not materials or sorted((s["id"], s["paper"]) for s in stocks) != sorted((i, p == "true") for i, p in materials):
        raise ValueError("material catalog differs from application")
    borders = re.findall(r"id: '(\d+-\d+)'", (ets / "pages/FrameBorders.ets").read_text())
    if not borders:
        raise ValueError("missing reference border catalog")
    for stock, _ in materials:
        json.loads(read(raw + f"engine/profiles/{stock}.json"))
    for asset in [f"materials/{i}.webp" for i, _ in materials] + [f"borders/{i}.webp" for i in borders]:
        data = read(raw + asset)
        if asset.startswith("borders/"):
            if hashlib.sha256(data).hexdigest() != expected.get(asset):
                raise ValueError(f"border content changed: {asset}")
        elif data != (source / "entry/src/main/resources/rawfile" / asset).read_bytes():
            raise ValueError(f"material cover changed: {asset}")
        if data[:4] != b"RIFF" or data[8:12] != b"WEBP" or int.from_bytes(data[4:8], "little") + 8 != len(data):
            raise ValueError(f"invalid WebP container: {asset}")
    print(f"PASS {len(actual)} engine files, {len(materials)} materials, {len(borders)} border overlays")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("package", type=Path)
    parser.add_argument("--source", type=Path, default=Path(__file__).resolve().parents[1])
    args = parser.parse_args()
    with ZipFile(args.package) as archive:
        if args.package.suffix == ".app":
            entries = [n for n in archive.namelist() if n.endswith(".hap")]
            if len(entries) != 1:
                raise ValueError(f"expected one entry HAP, found {entries}")
            with ZipFile(io.BytesIO(archive.read(entries[0]))) as entry:
                check(entry, args.source)
        else:
            check(archive, args.source)
