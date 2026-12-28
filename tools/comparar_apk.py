#!/usr/bin/env python3
"""Compara el contenido de dos APK después de descomprimirlo. Solo requiere Python 3."""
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


def grupo(path):
    if re.fullmatch(r'META-INF/[^/]+\.(?:SF|RSA|DSA|EC|MF)', path, re.I):
        return "firma_v1"
    if path.startswith("assets/"):
        if path.endswith((".gd", ".gdc", ".gdshader", ".gdshaderinc")):
            return "scripts_y_shaders"
        if path.endswith((".scn", ".tscn", ".res", ".tres")):
            return "escenas_y_recursos"
        if path.endswith((".import", ".remap", ".uid")):
            return "metadatos_de_importacion"
        if path.endswith((".ctex", ".ctexarray", ".png", ".jpg", ".jpeg", ".webp", ".svg", ".basis")):
            return "texturas"
        if path.endswith((".sample", ".wav", ".oggvorbisstr", ".mp3str", ".mp3", ".ogg")):
            return "audio"
        return "otros_datos_godot"
    if path.startswith("lib/") or path.endswith(".dex"):
        return "motor_y_codigo_android"
    return "contenedor_android"


def inventario(apk):
    with apk.open("rb") as f:
        digest = sha256(f)
    items = {}
    with zipfile.ZipFile(apk) as z:
        for zi in z.infolist():
            if zi.is_dir():
                continue
            if zi.filename in items:
                raise ValueError(f"{apk.name} contiene una ruta repetida: {zi.filename}")
            with z.open(zi) as f:
                items[zi.filename] = {"bytes": zi.file_size, "sha256": sha256(f)}
    return {"archivo": apk.name, "bytes": apk.stat().st_size, "sha256": digest, "entradas": items}


def comparar(a, b):
    x, y = a["entradas"], b["entradas"]
    stats, dif = {}, {}
    for ruta in sorted(x.keys() | y.keys()):
        cat = grupo(ruta)
        if ruta not in y:
            estado = "solo_original"
        elif ruta not in x:
            estado = "solo_nueva"
        elif x[ruta] == y[ruta]:
            estado = "identicas"
        else:
            estado = "distintas"
        stats.setdefault(cat, Counter())[estado] += 1
        if estado != "identicas":
            dif[ruta] = {"estado": estado, "original": x.get(ruta), "nueva": y.get(ruta)}
    total = sum(stats.values(), Counter())
    return {
        "original": {k:v for k,v in a.items() if k != "entradas"},
        "nueva": {k:v for k,v in b.items() if k != "entradas"},
        "apk_identica": a["sha256"] == b["sha256"],
        "total": total,
        "grupos": stats,
        "diferencias": dif,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("nueva", type=Path)
    parser.add_argument("--json", type=Path, help="Escribe el informe completo en esta ruta")
    parser.add_argument("--estricto", action="store_true", help="Devuelve 1 si cambia una entrada ajena a la firma v1")
    args = parser.parse_args()
    informe = comparar(inventario(args.original), inventario(args.nueva))
    if args.json:
        args.json.write_text(json.dumps(informe, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({k:v for k,v in informe.items() if k != "diferencias"}, ensure_ascii=False, indent=2))
    if args.estricto and any(grupo(r) != "firma_v1" for r in informe["diferencias"]):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
