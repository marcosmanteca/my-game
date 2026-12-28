extends RefCounted
const C = preload("res://src/game/catalog.gd")
const LEGACY_PROFILE := "user://distrito.json"
const PROFILE := "user://profile.json"
var ruta := PROFILE
var usar_respaldo = false
var ajustes = {"calidad": 1, "asistencia": true, "vibracion": true, "temblor": true, "numeros": true,
	"sangre": true, "volumen": 3, "mandos": 1, "zurdo": false}
var record = {"puntos": 0, "oleada": 0, "tiempo": 0, "bajas": 0, "partidas": 0, "total": 0,
	"tipos": C.vacio(11), "armas": C.vacio(8), "tiros": C.vacio(8)}

func cargar():
	usar_respaldo = false
	var candidates := [ruta, ruta + ".bak"]
	if ruta == PROFILE:
		candidates.append_array([LEGACY_PROFILE, LEGACY_PROFILE + ".bak"])
	for archivo in candidates:
		if !FileAccess.file_exists(archivo): continue
		var objeto = JSON.new()
		if objeto.parse(FileAccess.get_file_as_string(archivo)) != OK: continue
		if !(objeto.data is Dictionary): continue
		if !objeto.data.has("ajustes") and !objeto.data.has("record"): continue
		var a = objeto.data.get("ajustes", {})
		var r = objeto.data.get("record", {})
		if !(a is Dictionary) or !(r is Dictionary): continue
		for k in ajustes:
			if ajustes[k] is bool:
				if a.get(k) is bool: ajustes[k] = a[k]
			elif a.get(k) is float or a.get(k) is int:
				ajustes[k] = clampi(int(a[k]), 0, 4 if k == "volumen" else 2)
		for k in record:
			if record[k] is Array:
				if !(r.get(k) is Array) or r[k].size() != record[k].size(): continue
				for i in range(record[k].size()):
					if r[k][i] is float or r[k][i] is int: record[k][i] = maxi(0, int(r[k][i]))
			elif r.get(k) is float or r.get(k) is int: record[k] = maxi(0, int(r[k]))
		usar_respaldo = archivo != ruta
		break

func guardar() -> bool:
	var aux = ruta + ".tmp"
	var archivo = FileAccess.open(aux, FileAccess.WRITE)
	if archivo == null: return false
	archivo.store_string(JSON.stringify({"version": 1, "ajustes": ajustes, "record": record}))
	archivo.flush()
	if archivo.get_error() != OK: return false
	archivo.close()
	var dir = DirAccess.open("user://")
	if !usar_respaldo and dir.file_exists(ruta): dir.copy(ruta, ruta + ".bak")
	if dir.rename(aux, ruta) != OK: return false
	usar_respaldo = false
	return true

func registrar(g) -> bool:
	var nuevo = g.puntos > record.puntos
	record.puntos = maxi(g.puntos, record.puntos)
	record.oleada = maxi(g.ronda, record.oleada)
	record.tiempo = maxi(C.segundos(g.tiempo), record.tiempo)
	record.bajas = maxi(g.bajas, record.bajas)
	record.total += g.bajas
	record.partidas += 1
	for i in range(record.tipos.size()): record.tipos[i] += g.por_tipo[i]
	for i in range(record.armas.size()):
		record.armas[i] += g.por_arma[i]
		record.tiros[i] += g.tiros[i]
	return nuevo

static func favorita(v) -> String:
	var n = v.max()
	return C.ARMAS[v.find(n)][0] if n > 0 else "—"
