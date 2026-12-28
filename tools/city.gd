extends SceneTree
## Edit the map layout. The game reads assets/world/map.json.
## Run from the repository root after importing the project in Godot 4.7.2.
## godot --headless --path . --script tools/city.gd -- create
## godot --headless --path . --script tools/city.gd -- extract

const Calles = preload("res://src/game/streets.gd")
const Escena = preload("res://src/city/scene.gd")
const MAPA := "res://assets/world/map.json"
const ESCENA := "res://workshop/City.tscn"
const SALIDA := "res://build/map.edited.json"

func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["create", "extract"]:
		printerr("Choose create or extract. --replace only overwrites the output.")
		quit(2)
		return
	var create := args[0] == "create"
	var destino := ESCENA if create else SALIDA
	if FileAccess.file_exists(destino) and not args.has("--replace"):
		printerr("File already exists: ", destino, ". Move it aside or add --replace.")
		quit(2)
		return
	var dir := ProjectSettings.globalize_path(destino.get_base_dir())
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		printerr("Could not create ", dir)
		quit(1)
		return
	var error: String
	if create:
		error = create_escena()
	elif not FileAccess.file_exists(ESCENA):
		error = "Create the workshop scene first."
	else:
		var archivo: PackedScene = load(ESCENA)
		if archivo == null:
			error = "Could not read the workshop scene."
		else:
			var escena := archivo.instantiate()
			error = extract(escena)
			escena.free()
	if not error.is_empty():
		printerr(error)
		quit(1)
		return
	print("Saved to ", ProjectSettings.globalize_path(destino))
	quit()

func create_escena() -> String:
	# Use the same meshes, materials, and textures as the game.
	var barrio = Calles.new()
	var mundo = Escena.new()
	mundo.preparar(barrio)
	var ciudad := Node3D.new()
	ciudad.name = "DistrictZero"
	ciudad.set_meta("map_sha256", FileAccess.get_sha256(MAPA))
	var piezas := Node3D.new()
	piezas.name = "Objects"
	ciudad.add_child(piezas)
	piezas.owner = ciudad
	var suelo := Node3D.new()
	suelo.name = "Ground"
	ciudad.add_child(suelo)
	suelo.owner = ciudad
	var mallas := {}
	for i in range(4 + barrio.props.size()):
		var obj: MeshInstance3D = mundo.estaticos.get_child(i)
		var nodo := MeshInstance3D.new()
		nodo.transform = obj.transform
		nodo.cast_shadow = obj.cast_shadow
		nodo.material_override = obj.material_override
		if i < 4:
			nodo.name = "Ground%d" % i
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
			nodo.set_meta("index", id)
			piezas.add_child(nodo)
		nodo.owner = ciudad
	var signage: Node3D = mundo.estaticos.get_node("EnglishSigns").duplicate()
	ciudad.add_child(signage)
	signage.owner = ciudad
	for plate in signage.get_children():
		plate.owner = ciudad
		for label in plate.get_children():
			label.owner = ciudad
	var cam := Camera3D.new()
	cam.name = "Overview"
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
	return "" if ok else "Could not save the 3D view."

func extract(ciudad: Node) -> String:
	if ciudad.get_meta("map_sha256", "") != FileAccess.get_sha256(MAPA):
		return "The map JSON changed after this view was created. Review pending edits before rebuilding the view."
	var objetos = ciudad.get_node_or_null("Objects")
	var datos = JSON.parse_string(FileAccess.get_file_as_string(MAPA))
	if not objetos is Node3D or not datos is Array or objetos.get_child_count() != datos.size():
		return "The object list changed. Add or remove objects in the JSON file."
	if not ciudad.transform.is_equal_approx(Transform3D.IDENTITY) or not objetos.transform.is_equal_approx(Transform3D.IDENTITY):
		return "Move individual objects and leave the groups at the origin."
	var vistos := {}
	var cambios := 0
	for nodo in objetos.get_children():
		var id = nodo.get_meta("index", -1)
		if not nodo is MeshInstance3D or not id is int or id < 0 or id >= datos.size() or vistos.has(id):
			return "Missing, duplicate, or invalid object index."
		vistos[id] = true
		var dato = datos[id]
		var pos: Vector3 = nodo.position
		var giro := atan2(-nodo.basis.x.z, nodo.basis.x.x)
		var pasos := roundi(giro / (PI / 2))
		if not nodo.basis.is_equal_approx(Basis(Vector3.UP, pasos * PI / 2)) or not is_equal_approx(pos.y, 0.012):
			return "%s supports X/Z movement and 90-degree turns around Y." % nodo.name
		if not pos.is_finite() or absf(pos.x) > 44 or absf(pos.z) > 44:
			return "%s is outside the ground tiles." % nodo.name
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
				return "%s blocks the starting position." % nodo.name
		cambios += 1
	var resultado := FileAccess.open(SALIDA, FileAccess.WRITE)
	if not resultado:
		return "Could not write the proposed map."
	if cambios == 0:
		resultado.store_buffer(FileAccess.get_file_as_bytes(MAPA))
	else:
		resultado.store_string(JSON.stringify(datos, " ", false))
	resultado.flush()
	var ok := resultado.get_error() == OK
	resultado.close()
	print("Objects moved or rotated: ", cambios)
	return "" if ok else "Could not save the map."
