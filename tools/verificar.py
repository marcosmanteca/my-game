#!/usr/bin/env python3
"""Ejecuta los mismos casos de prueba contra el proyecto y las APK de confianza indicadas."""
import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import subprocess
import sys
import tempfile
import zipfile

from comparar_apk import comparar, grupo, inventario

RAIZ = Path(__file__).resolve().parents[1]
MARCA = "DISTRITO_RESULTADO "


def empaquetar(apk, salida):
    """Conserva las rutas res:// y omite el arranque Android y el índice de montaje disperso."""
    cantidad = 0
    with zipfile.ZipFile(apk) as origen, zipfile.ZipFile(salida, "w") as destino:
        for entrada in origen.infolist():
            nombre = entrada.filename
            if (entrada.is_dir() or not nombre.startswith("assets/") or
                    nombre.startswith("assets/dexopt/") or nombre in ("assets/_cl_", "assets/assets.sparsepck")):
                continue
            ruta = PurePosixPath(nombre[7:])
            if ruta.is_absolute() or ".." in ruta.parts or "\\" in nombre:
                raise ValueError(f"Ruta de recurso inesperada en {apk.name}")
            destino.writestr(str(ruta), origen.read(entrada))
            cantidad += 1
        if "project.binary" not in destino.namelist():
            raise ValueError("Falta project.binary")
    return cantidad


def lanzar(godot, flags):
    proceso = subprocess.run([godot, *map(str, flags)], encoding="utf-8", errors="replace",
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=360)
    if proceso.returncode or "ERROR:" in proceso.stdout or "instances were leaked" in proceso.stdout:
        print(proceso.stdout, file=sys.stderr)
        raise RuntimeError("Falló una prueba de Godot. Revisa la salida anterior.")
    return proceso.stdout.splitlines()


def probar(godot, flags, capturas):
    opciones = ["--headless"] if capturas is None else [
        "--fixed-fps", "60", "--resolution", "1280x720", "--audio-driver", "Dummy"]
    script = "partidas.gd" if capturas is None else "controles.gd"
    opciones.extend([*flags, "--script", RAIZ / "test" / script])
    if capturas is not None:
        opciones.extend(["--", capturas])
    lineas = lanzar(godot, opciones)
    resultados = [json.loads(s[len(MARCA):]) for s in lineas if s.startswith(MARCA)]
    if len(resultados) != 1 or resultados[0]["fallos"] or resultados[0]["pruebas"] <= 0:
        raise RuntimeError(f"Resultado incompleto en {script}")
    res = resultados[0]
    if capturas is not None:
        res["sha256_png"] = {
            nombre: hashlib.sha256((capturas / (nombre + ".png")).read_bytes()).hexdigest()
            for nombre in res["pantallas"]
        }
    return res


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--original", type=Path, help="APK de referencia")
    parser.add_argument("--nueva", type=Path, help="APK que debe reproducir la referencia")
    parser.add_argument("--paralela", type=Path, help="APK con ID distinto. Se compara el juego.")
    parser.add_argument("--visual", action="store_true", help="Dibuja la interfaz y compara los PNG")
    parser.add_argument("--capturas", type=Path, help="Carpeta para conservar las capturas de --visual")
    parser.add_argument("--informe", type=Path, help="Escribe el informe JSON")
    args = parser.parse_args()
    if args.capturas and not args.visual:
        parser.error("--capturas requiere --visual")
    version = subprocess.check_output([args.godot, "--version"], text=True).strip()
    informe = {"motor": version, "casos": {}, "comparaciones": {}, "fallos": []}
    print("Motor", version, flush=True)
    inventarios = {}
    with tempfile.TemporaryDirectory(prefix="distrito-pruebas-") as carpeta:
        base = Path(carpeta)
        png = args.capturas.resolve() if args.capturas else base
        lanzar(args.godot, ["--headless", "--path", RAIZ, "--import"])
        for nombre, archivo in [("editable", None), ("original", args.original),
                                ("nueva", args.nueva), ("paralela", args.paralela)]:
            if nombre != "editable" and archivo is None:
                continue
            caso = informe["casos"][nombre] = {}
            if archivo is None:
                flags = ["--path", RAIZ]
            else:
                pack = base / (nombre + ".zip")
                inventarios[nombre] = inventario(archivo)
                caso["sha256_apk"] = inventarios[nombre]["sha256"]
                caso["archivos_godot"] = empaquetar(archivo, pack)
                flags = ["--main-pack", pack]
            caso["logica"] = probar(args.godot, flags, None)
            if args.visual:
                caso["interfaz"] = probar(args.godot, flags, png / nombre)
            for seccion in ("logica", "interfaz"):
                if seccion not in caso:
                    continue
                print(nombre, seccion, caso[seccion]["pruebas"], "comprobaciones superadas", flush=True)
                if caso[seccion] != informe["casos"]["editable"][seccion]:
                    informe["fallos"].append(f"{nombre} difiere del editable en {seccion}")
    referencia = "original" if "original" in inventarios else "nueva"
    if referencia in inventarios:
        for nombre, datos in inventarios.items():
            if nombre == referencia:
                continue
            comparacion = comparar(inventarios[referencia], datos)
            informe["comparaciones"][nombre] = comparacion
            for ruta in comparacion["diferencias"]:
                if grupo(ruta) == "firma_v1":
                    continue
                if nombre == "paralela" and ruta in ("AndroidManifest.xml", "resources.arsc"):
                    continue
                informe["fallos"].append(f"{nombre} difiere en {ruta}")
    if args.informe:
        args.informe.parent.mkdir(parents=True, exist_ok=True)
        args.informe.write_text(json.dumps(informe, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if informe["fallos"]:
        print("\n".join(informe["fallos"]), file=sys.stderr)
        return 1
    print("Todas las comprobaciones solicitadas han pasado.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
