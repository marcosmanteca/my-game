#!/usr/bin/env python3
"""Genera una APK ARM64 desde una copia limpia del proyecto. Requiere Godot y su SDK Android."""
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
        # El editor suele imprimir rutas locales. No difundas un registro sin revisarlo.
        print(salida.stdout, file=sys.stderr)
        raise RuntimeError(f"Godot falló durante {opciones[0]}")
    for linea in salida.stdout.splitlines():
        if any(s in linea for s in ("WARNING:", "mallas del kit original", "importación nueva")):
            print(linea)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("salida", type=Path, help="Ruta de la nueva APK")
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--paralela", action="store_true", help="Usa un paquete independiente para pruebas")
    parser.add_argument("--debug", action="store_true", help="Usa la plantilla y firma de depuración de Godot")
    args = parser.parse_args()
    destino = args.salida.resolve()
    if destino.suffix.lower() != ".apk" or destino.exists():
        parser.error("Indica una ruta .apk nueva para evitar sobrescribir otra compilación.")
    if not args.debug:
        claves = ["GODOT_ANDROID_KEYSTORE_RELEASE_" + s for s in ("PATH", "USER", "PASSWORD")]
        if not all(os.environ.get(k) for k in claves):
            parser.error("Faltan las variables de firma de publicación. Consulta el README o usa --debug.")
        if not Path(os.environ[claves[0]]).is_absolute() or not Path(os.environ[claves[0]]).is_file():
            parser.error("La ruta del almacén de claves debe ser absoluta y apuntar a un archivo existente.")
    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    print("Motor", version, flush=True)
    if not version.startswith("4.7.2.stable"):
        print("Aviso. La referencia se exportó con 4.7.2 estable.", file=sys.stderr)
    with tempfile.TemporaryDirectory(prefix="distrito-export-") as carpeta:
        proyecto = Path(carpeta) / "proyecto"
        ignorar = shutil.ignore_patterns(".git", ".godot", "__pycache__", "*.apk", "*.idsig",
                                        "*.p12", "*.jks", "*.keystore", ".env", ".env.*")
        shutil.copytree(RAIZ, proyecto, ignore=ignorar)
        archivo = proyecto / "export_presets.cfg"
        if args.paralela:
            texto = archivo.read_text(encoding="utf-8")
            paquete = f'package/unique_name="{ID}"'
            if texto.count(paquete) != 1 or texto.count('package/name="Distrito Cero"') != 1:
                raise RuntimeError("Revisa el paquete y el nombre del preset antes de generar la variante paralela.")
            texto = texto.replace(paquete, f'package/unique_name="{ID}.prueba"')
            texto = texto.replace('package/name="Distrito Cero"', 'package/name="Distrito Cero Prueba"')
            archivo.write_text(texto, encoding="utf-8")
        apk = Path(carpeta) / "DistritoCero.apk"
        print("Importando recursos sin caché…", flush=True)
        ejecutar(args.godot, proyecto, "--import")
        print("Exportando la APK…", flush=True)
        ejecutar(args.godot, proyecto, "--export-debug" if args.debug else "--export-release",
                 "Android", str(apk))
        with zipfile.ZipFile(apk) as z:
            if z.testzip() is not None or not {"assets/project.binary", "AndroidManifest.xml",
                                                "lib/arm64-v8a/libgodot_android.so"} <= set(z.namelist()):
                raise RuntimeError("La APK está incompleta o dañada.")
        destino.parent.mkdir(parents=True, exist_ok=True)
        with apk.open("rb") as origen, destino.open("xb") as final:
            shutil.copyfileobj(origen, final)
    print("Generada", destino)
    print("SHA-256", hashlib.sha256(destino.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
