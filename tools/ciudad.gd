extends SceneTree
## Herramienta de edición del mapa. La partida sigue leyendo solo assets/world/map.json.
## Uso desde la raíz tras importar el proyecto con el editor de Godot 4.7.2.
## godot --headless --path . --script tools/ciudad.gd -- crear
## godot --headless --path . --script tools/ciudad.gd -- extraer

const Calles = preload("res://src/game/calles.gd")
const Escena = preload("res://src/city/escena.gd")
const MAPA := "res://assets/world/map.json"
const ESCENA := "res://taller/Ciudad.tscn"
const SALIDA := "res://build/map.editado.json"

func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["crear", "extraer"]:
		printerr("Elige crear o extraer. El modificador --reemplazar solo afecta a la salida.")
		quit(2)
		return
	var crear := args[0] == "crear"
	var destino := ESCENA if crear else SALIDA
	if FileAccess.file_exists(destino) and not args.has("--reemplazar"):
		printerr("Ya existe ", destino, ". Guárdalo aparte o añade --reemplazar.")
		quit(2)
		return
	var dir := ProjectSettings.globalize_path(destino.get_base_dir())
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		printerr("No se pudo crear ", dir)
		quit(1)
		return
	var error: String
	if crear:
		error = crear_escena()
	elif not FileAccess.file_exists(ESCENA):
		error = "Primero crea la escena de trabajo."
	else:
		var archivo: PackedScene = load(ESCENA)
		if archivo == null:
			error = "No se pudo leer la escena de trabajo."
		else:
			var escena := archivo.instantiate()
			error = extraer(escena)
			escena.free()
	if not error.is_empty():
		printerr(error)
		quit(1)
		return
	print("Guardado en ", ProjectSettings.globalize_path(destino))
	quit()

func crear_escena() -> String:
	# La misma rutina que usa el juego coloca mallas, materiales y texturas.
	var barrio = Calles.new()
	var mundo = Escena.new()
	mundo.preparar(barrio)
	var ciudad := Node3D.new()
	ciudad.name = "DistritoCero"
	ciudad.set_meta("sha256_mapa", FileAccess.get_sha256(MAPA))
	var piezas := Node3D.new()
	piezas.name = "Objetos"
	ciudad.add_child(piezas)
	piezas.owner = ciudad
	var suelo := Node3D.new()
	suelo.name = "Suelo"
	ciudad.add_child(suelo)
	suelo.owner = ciudad
	var mallas := {}
	for i in range(mundo.estaticos.get_child_count()):
		var obj: MeshInstance3D = mundo.estaticos.get_child(i)
		var nodo := MeshInstance3D.new()
		nodo.transform = obj.transform
		nodo.cast_shadow = obj.cast_shadow
		nodo.material_override = obj.material_override
		if i < 4:
			nodo.name = "Suelo%d" % i
			nodo.mesh = obj.mesh
			suelo.add_child(nodo)
		else:
			var id := i - 4
			var dato = barrio.props[id]
			var tipo: String = dato.model + str(int(dato.style))
			if not mallas.has(tipo):
				mallas[tipo] = obj.mesh.duplicate(true)
			nodo.mesh = mallas[tipo]
			nodo.name = "%03d_%s" % [id, tipo]
			nodo.set_meta("indice", id)
			piezas.add_child(nodo)
		nodo.owner = ciudad
	var cam := Camera3D.new()
	cam.name = "VistaGeneral"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 89
	cam.rotation.x = -Escena.ANG
	cam.position = Vector3(0, 60 * Escena.PISO, 60 * Escena.ALTURA)
	ciudad.add_child(cam)
	cam.owner = ciudad
	var paquete := PackedScene.new()
	var ok := paquete.pack(ciudad) == OK and ResourceSaver.save(paquete, ESCENA) == OK
	mundo.free()
	ciudad.free()
	return "" if ok else "No se pudo guardar la vista 3D."

func extraer(ciudad: Node) -> String:
	if ciudad.get_meta("sha256_mapa", "") != FileAccess.get_sha256(MAPA):
		return "El JSON ha cambiado desde que se creó la vista. Revisa los cambios antes de regenerarla."
	var objetos = ciudad.get_node_or_null("Objetos")
	var datos = JSON.parse_string(FileAccess.get_file_as_string(MAPA))
	if not objetos is Node3D or not datos is Array or objetos.get_child_count() != datos.size():
		return "La lista de objetos ha cambiado. Para añadir o retirar piezas edita el JSON."
	if not ciudad.transform.is_equal_approx(Transform3D.IDENTITY) or not objetos.transform.is_equal_approx(Transform3D.IDENTITY):
		return "Mueve los objetos individuales y deja los grupos en su origen."
	var vistos := {}
	var cambios := 0
	for nodo in objetos.get_children():
		var id = nodo.get_meta("indice", -1)
		if not nodo is MeshInstance3D or not id is int or id < 0 or id >= datos.size() or vistos.has(id):
			return "Índice de objeto ausente, repetido o inválido."
		vistos[id] = true
		var dato = datos[id]
		var pos: Vector3 = nodo.position
		var giro := atan2(-nodo.basis.x.z, nodo.basis.x.x)
		var pasos := roundi(giro / (PI / 2))
		if not nodo.basis.is_equal_approx(Basis(Vector3.UP, pasos * PI / 2)) or not is_equal_approx(pos.y, 0.012):
			return "En %s solo se admiten movimientos en X/Z y giros de 90 grados en Y." % nodo.name
		if not pos.is_finite() or absf(pos.x) > 44 or absf(pos.z) > 44:
			return "%s queda fuera del suelo." % nodo.name
		var yaw := posmod(pasos, 4) * 90
		if absf(pos.x - dato.x) < 0.0001 and absf(pos.z - dato.z) < 0.0001 and yaw == posmod(int(dato.yaw), 360):
			continue
		if posmod(yaw - int(dato.yaw), 180) == 90:
			var ancho = dato.w
			dato.w = dato.h
			dato.h = ancho
		dato.x = snappedf(pos.x, 0.001)
		dato.z = snappedf(pos.z, 0.001)
		dato.yaw = yaw
		if dato.solid and dato.model != "perimeter":
			var tam := Vector2(dato.w, dato.h)
			if Rect2(Vector2(dato.x, dato.z) - tam * 0.5, tam).grow(0.36).has_point(Vector2.ZERO):
				return "%s bloquea la posición de inicio." % nodo.name
		cambios += 1
	var resultado := FileAccess.open(SALIDA, FileAccess.WRITE)
	if not resultado:
		return "No se puede escribir la nueva copia del mapa."
	if cambios == 0:
		resultado.store_buffer(FileAccess.get_file_as_bytes(MAPA))
	else:
		resultado.store_string(JSON.stringify(datos, " ", false))
	resultado.flush()
	var ok := resultado.get_error() == OK
	resultado.close()
	print("Objetos con cambios de posición o giro ", cambios)
	return "" if ok else "Error al escribir el mapa."
