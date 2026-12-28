#!/usr/bin/env python3
"""Verify the editable project and optionally the Godot resources inside its Android build."""
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
RESULT = "DISTRICT_ZERO_RESULT "


def run(godot, arguments):
    process = subprocess.run(
        [godot, *map(str, arguments)], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        encoding="utf-8", errors="replace", timeout=360,
    )
    if process.returncode or "ERROR:" in process.stdout or "instances were leaked" in process.stdout:
        raise RuntimeError(process.stdout)
    return process.stdout.splitlines()


def pack_game(apk, archive):
    with zipfile.ZipFile(apk) as source, zipfile.ZipFile(archive, "w") as target:
        for entry in source.infolist():
            name = entry.filename
            if (entry.is_dir() or not name.startswith("assets/") or
                    name.startswith("assets/dexopt/") or name in ("assets/_cl_", "assets/assets.sparsepck")):
                continue
            path = PurePosixPath(name[len("assets/"):])
            if path.is_absolute() or ".." in path.parts or "\\" in name:
                raise ValueError(f"Unexpected resource path in {apk.name}: {name}")
            target.writestr(str(path), source.read(entry))
        if "project.binary" not in target.namelist():
            raise ValueError(f"Missing Godot project in {apk.name}")


def check(godot, project, script, captures=None):
    if captures is None:
        flags = ["--headless"]
    else:
        captures.mkdir(parents=True, exist_ok=True)
        flags = ["--fixed-fps", "60", "--resolution", "1280x720", "--audio-driver", "Dummy"]
    flags += [*project, "--script", ROOT / "test" / script]
    if captures is not None:
        flags += ["--", captures]
    lines = run(godot, flags)
    payloads = [json.loads(line[len(RESULT):]) for line in lines if line.startswith(RESULT)]
    if len(payloads) != 1 or payloads[0]["failures"] or payloads[0]["checks"] < 1:
        raise RuntimeError(f"No successful result from {script}")
    result = payloads[0]
    if captures is not None:
        result["sha256_png"] = {
            name: hashlib.sha256((captures / (name + ".png")).read_bytes()).hexdigest()
            for name in result["screens"]
        }
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--apk", type=Path, help="Compare the built APK against the editable project")
    parser.add_argument("--visual", action="store_true", help="Run the graphical interface tests")
    parser.add_argument("--captures", type=Path, help="Keep the visual test screenshots")
    parser.add_argument("--report", type=Path, help="Write the verification report as JSON")
    args = parser.parse_args()
    if args.captures and not args.visual:
        parser.error("--captures requires --visual")
    engine = subprocess.check_output([args.godot, "--version"], text=True).strip()
    print("Engine:", engine, flush=True)
    run(args.godot, ["--headless", "--path", ROOT, "--import"])
    with tempfile.TemporaryDirectory(prefix="district-zero-tests-") as folder:
        temporary = Path(folder)
        capture_root = args.captures.resolve() if args.captures else temporary / "captures"
        targets = {"editable": ["--path", ROOT]}
        if args.apk:
            archive = temporary / "android-game.zip"
            pack_game(args.apk, archive)
            targets["apk"] = ["--main-pack", archive]
        report = {"engine": engine, "targets": {}}
        for name, project in targets.items():
            results = {"logic": check(args.godot, project, "runs.gd")}
            if args.visual:
                results["interface"] = check(args.godot, project, "controls.gd", capture_root / name)
            report["targets"][name] = results
            for suite, result in results.items():
                print(name, suite, result["checks"], "checks passed", flush=True)
        if args.apk and report["targets"]["apk"] != report["targets"]["editable"]:
            raise RuntimeError("The Android assets and editable project produced different results")
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print("All requested checks passed.")


if __name__ == "__main__":
    main()
