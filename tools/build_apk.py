#!/usr/bin/env python3
"""Build an ARM64 APK from a clean copy. Requires Godot and the Android SDK."""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

RAIZ = Path(__file__).resolve().parents[1]
ID = "com.distritocero.supervivencia"


def ejecutar(godot, proyecto, *opciones):
    orden = [godot, "--headless", "--path", str(proyecto), *opciones]
    salida = subprocess.run(orden, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            encoding="utf-8", errors="replace", timeout=900)
    if salida.returncode or "ERROR:" in salida.stdout:
        # Godot can include local paths in its output.
        print(salida.stdout, file=sys.stderr)
        raise RuntimeError(f"Godot failed during {opciones[0]}")
    for linea in salida.stdout.splitlines():
        if any(s in linea for s in ("WARNING:", "precision mesh reference")):
            print(linea)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("salida", type=Path, help="Path for the new APK")
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--side-by-side", action="store_true", help="Use a separate application ID for testing")
    parser.add_argument("--debug", action="store_true", help="Use Godot's debug template and signing key")
    args = parser.parse_args()
    destino = args.salida.resolve()
    if destino.suffix.lower() != ".apk" or destino.exists():
        parser.error("Choose a new .apk path to avoid replacing an existing build.")
    if not args.debug:
        claves = ["GODOT_ANDROID_KEYSTORE_RELEASE_" + s for s in ("PATH", "USER", "PASSWORD")]
        if not all(os.environ.get(k) for k in claves):
            parser.error("Set the release signing variables described in the README or use --debug.")
        if not Path(os.environ[claves[0]]).is_absolute() or not Path(os.environ[claves[0]]).is_file():
            parser.error("The keystore path must be absolute and point to an existing file.")
    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    print("Engine", version, flush=True)
    if not version.startswith("4.7.2.stable"):
        print("Warning: this project is tested with Godot 4.7.2 stable.", file=sys.stderr)
    with tempfile.TemporaryDirectory(prefix="distrito-export-") as carpeta:
        proyecto = Path(carpeta) / "project"
        ignorar = shutil.ignore_patterns(".git", ".godot", "__pycache__", "*.apk", "*.idsig",
                                        "*.p12", "*.jks", "*.keystore", ".env", ".env.*")
        shutil.copytree(RAIZ, proyecto, ignore=ignorar)
        archivo = proyecto / "export_presets.cfg"
        if args.side_by_side:
            texto = archivo.read_text(encoding="utf-8")
            paquete = f'package/unique_name="{ID}"'
            if texto.count(paquete) != 1 or texto.count('package/name="Distrito Cero"') != 1:
                raise RuntimeError("Check the application ID and name in the Android preset.")
            texto = texto.replace(paquete, f'package/unique_name="{ID}.test"')
            texto = texto.replace('package/name="Distrito Cero"', 'package/name="Distrito Cero Pruebas"')
            archivo.write_text(texto, encoding="utf-8")
        apk = Path(carpeta) / "DistrictZero.apk"
        print("Importing assets from scratch...", flush=True)
        ejecutar(args.godot, proyecto, "--import")
        print("Exporting the APK...", flush=True)
        ejecutar(args.godot, proyecto, "--export-debug" if args.debug else "--export-release",
                 "Android", str(apk))
        with zipfile.ZipFile(apk) as z:
            if z.testzip() is not None or not {"assets/project.binary", "AndroidManifest.xml",
                                                "lib/arm64-v8a/libgodot_android.so"} <= set(z.namelist()):
                raise RuntimeError("The APK is incomplete or invalid.")
        destino.parent.mkdir(parents=True, exist_ok=True)
        with apk.open("rb") as origen, destino.open("xb") as final:
            shutil.copyfileobj(origen, final)
    print("Built", destino)
    print("SHA-256", hashlib.sha256(destino.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
