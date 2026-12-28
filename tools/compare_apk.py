#!/usr/bin/env python3
"""Compare two APKs by their uncompressed entries. Requires Python 3."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import sys
import zipfile


def sha256(stream):
    h = hashlib.sha256()
    for block in iter(lambda: stream.read(1024 * 1024), b''):
        h.update(block)
    return h.hexdigest()


def group(path):
    if re.fullmatch(r'META-INF/[^/]+\.(?:SF|RSA|DSA|EC|MF)', path, re.I):
        return "v1_signature"
    if path.startswith("assets/"):
        if path.endswith((".gd", ".gdc", ".gdshader", ".gdshaderinc")):
            return "scripts_and_shaders"
        if path.endswith((".scn", ".tscn", ".res", ".tres")):
            return "scenes_and_resources"
        if path.endswith((".import", ".remap", ".uid")):
            return "import_metadata"
        if path.endswith((".ctex", ".ctexarray", ".png", ".jpg", ".jpeg", ".webp", ".svg", ".basis")):
            return "textures"
        if path.endswith((".sample", ".wav", ".oggvorbisstr", ".mp3str", ".mp3", ".ogg")):
            return "audio"
        return "other_godot_data"
    if path.startswith("lib/") or path.endswith(".dex"):
        return "android_engine_and_code"
    return "android_container"


def inventory(apk):
    with apk.open("rb") as f:
        digest = sha256(f)
    items = {}
    with zipfile.ZipFile(apk) as z:
        for zi in z.infolist():
            if zi.is_dir():
                continue
            if zi.filename in items:
                raise ValueError(f"{apk.name} contains a duplicate path: {zi.filename}")
            with z.open(zi) as f:
                items[zi.filename] = {"bytes": zi.file_size, "sha256": sha256(f)}
    return {"file": apk.name, "bytes": apk.stat().st_size, "sha256": digest, "entries": items}


def compare(a, b):
    x, y = a["entries"], b["entries"]
    stats, dif = {}, {}
    for path in sorted(x.keys() | y.keys()):
        cat = group(path)
        if path not in y:
            status = "baseline_only"
        elif path not in x:
            status = "build_only"
        elif x[path] == y[path]:
            status = "identical"
        else:
            status = "different"
        stats.setdefault(cat, Counter())[status] += 1
        if status != "identical":
            dif[path] = {"status": status, "original": x.get(path), "build": y.get(path)}
    total = sum(stats.values(), Counter())
    return {
        "original": {k:v for k,v in a.items() if k != "entries"},
        "build": {k:v for k,v in b.items() if k != "entries"},
        "apk_identical": a["sha256"] == b["sha256"],
        "total": total,
        "groups": stats,
        "differences": dif,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("build", type=Path)
    parser.add_argument("--json", type=Path, help="Write the full report to this path")
    parser.add_argument("--strict", action="store_true", help="Exit 1 if an entry outside the v1 signature differs")
    args = parser.parse_args()
    report = compare(inventory(args.original), inventory(args.build))
    if args.json:
        args.json.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({k:v for k,v in report.items() if k != "differences"}, ensure_ascii=False, indent=2))
    if args.strict and any(group(r) != "v1_signature" for r in report["differences"]):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
