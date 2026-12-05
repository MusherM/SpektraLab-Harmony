"""Snapshot expected output filenames before saving, then decode every new album URI."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import shlex
import subprocess
import uuid


def device(*args):
    return subprocess.check_output(["hdc", "-t", options.target, *args], text=True)


def album(name):
    output = device("shell", shlex.join(["mediatool", "query", name, "-u"]))
    count = re.search(r"find (\d+) result", output)
    uris = re.findall(r'"(file://media/Photo/\d+/[^"]+)"', output)
    if not count or int(count[1]) != len(uris) or len(set(uris)) != len(uris):
        raise RuntimeError(f"unrecognized album query for {name}: {output}")
    return set(uris)


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("mode", choices=["before", "verify"])
parser.add_argument("target")
parser.add_argument("names", type=Path, help="one expected output filename per input, including repeated names")
parser.add_argument("run", type=Path, help="new evidence directory for this export")
parser.add_argument("--expected-total", type=int, help="number saved when a batch is stopped early")
options = parser.parse_args()
counts = Counter(options.names.read_text().splitlines())
if not counts or any(not n.lower().endswith((".jpg", ".png", ".heic")) or n != Path(n).name for n in counts):
    raise ValueError("expected JPEG, PNG or HEIC basenames")
snapshot = options.run / "before.json"
current = {name: sorted(album(name)) for name in counts}
if options.mode == "before":
    options.run.mkdir(parents=True, exist_ok=False)
    snapshot.write_text(json.dumps([options.target, counts, current]))
else:
    target, expected, previous = json.loads(snapshot.read_text())
    if (target, expected) != (options.target, counts):
        raise ValueError("target or expected filenames changed")
    records = []
    new_counts = {name: len(set(current[name]) - set(previous[name])) for name in counts}
    target_count = sum(counts.values()) if options.expected_total is None else options.expected_total
    (options.run / "observed.json").write_text(json.dumps({
        name: sorted(set(uris) - set(previous[name])) for name, uris in current.items()
    }, indent=2))
    if sum(new_counts.values()) != target_count:
        raise ValueError(f"expected {target_count} new assets, found {sum(new_counts.values())}: {new_counts}")
    for name, count in counts.items():
        fresh = set(current[name]) - set(previous[name])
        if len(fresh) > count:
            raise ValueError(f"{name}: expected {count} new assets, found {len(fresh)}")
        for uri in sorted(fresh):
            remote = "/data/local/tmp/spek-verify-" + uuid.uuid4().hex + Path(name).suffix
            local = options.run / (uri.split("/")[4] + Path(name).suffix)
            try:
                device("shell", shlex.join(["mediatool", "recv", uri, remote]))
                transfer = device("file", "recv", remote, str(local))
                if "FileTransfer finish" not in transfer:
                    raise RuntimeError(transfer)
            finally:
                device("shell", "rm -f " + remote)
            if name.lower().endswith((".png", ".heic")):
                from PIL import Image
                expected_format = "PNG"
                if name.lower().endswith(".heic"):
                    from pillow_heif import register_heif_opener
                    register_heif_opener()
                    expected_format = "HEIF"
                with Image.open(local) as img:
                    if img.format != expected_format:
                        raise ValueError(f"expected {expected_format}, got {img.format}")
                    img.verify()
                with Image.open(local) as img:
                    img.load()
            else:
                subprocess.run(["djpeg", "-strict", "-outfile", "/dev/null", str(local)], check=True)
            records.append(dict(uri=uri, name=name, bytes=local.stat().st_size,
                                sha256=hashlib.sha256(local.read_bytes()).hexdigest()))
    if len({r["uri"] for r in records}) != target_count:
        raise ValueError("duplicate URI")
    with (options.run / "verified.json").open("x") as out:
        json.dump(records, out, indent=2)
    print(f"PASS {len(records)} new album assets fully decoded")
