@tool
extends EditorScenePostImport
## La conversión a GLB vuelve a cuantizar vértices, normales y niveles de detalle.
## Solo para la versión recuperada se reutilizan las mallas exactas de la APK.
## Si cambia el GLB o su configuración en disco se respeta la importación nueva.

const SHA_GLB = "57a8651bda0a11c992a840d86f1d2f2ce7f004d36cfb709b6f9770a8f9d2acc6"
const SHA_IMPORT = "4f358e0cda8731f11b36133d30810d18ca5e0f06909595feeabf5f3c1da801fe"
const REFERENCIA = "res://tools/fidelidad/kit_1_0.tscn"

func _post_import(scene: Node) -> Object:
	var fuente := get_source_file()
	if FileAccess.get_sha256(fuente) != SHA_GLB or not FileAccess.file_exists(fuente + ".import"):
		print("Kit 3D modificado. Se conserva la importación nueva.")
		return scene
	var ajustes := FileAccess.get_file_as_string(fuente + ".import").replace("\r\n", "\n")
	if ajustes.sha256_text() != SHA_IMPORT:
		print("Ajustes del kit modificados. Se conserva la importación nueva.")
		return scene
	if not FileAccess.file_exists(REFERENCIA):
		push_warning("Falta la escena de precisión. Se usará el GLB.")
		return scene
	var recurso := ResourceLoader.load(REFERENCIA, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
	if not recurso is PackedScene or not recurso.can_instantiate():
		push_warning("No se pudo cargar la escena de precisión. Se usará el GLB.")
		return scene
	print("Restaurando la precisión de las mallas del kit original...")
	var original: Node = recurso.instantiate()
	# El importador asigna los mismos identificadores de subrecursos al serializar.
	for item: MeshInstance3D in original.find_children("*", "MeshInstance3D", true, false):
		var mesh: ArrayMesh = item.mesh
		mesh.resource_scene_unique_id = ""
		if mesh.shadow_mesh:
			mesh.shadow_mesh.resource_scene_unique_id = ""
		for i in range(mesh.get_surface_count()):
			var material := mesh.surface_get_material(i)
			if material:
				material.resource_scene_unique_id = ""
	scene.free()
	return original
