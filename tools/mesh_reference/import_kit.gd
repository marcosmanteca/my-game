@tool
extends EditorScenePostImport
## GLB conversion requantizes vertices, normals, and levels of detail.
## Use the precision mesh reference for the baseline kit.
## Import edited models and settings normally.

const SHA_GLB = "57a8651bda0a11c992a840d86f1d2f2ce7f004d36cfb709b6f9770a8f9d2acc6"
const SHA_IMPORT = "58f9143090fc229f5a6b140cff6f79bb22923385e07beaa0c5dd93fceae5c8e9"
const REFERENCIA = "res://tools/mesh_reference/baseline_kit.tscn"

func _post_import(scene: Node) -> Object:
	var fuente := get_source_file()
	if FileAccess.get_sha256(fuente) != SHA_GLB or not FileAccess.file_exists(fuente + ".import"):
		print("The 3D kit changed. Using the new import.")
		return scene
	var ajustes := FileAccess.get_file_as_string(fuente + ".import").replace("\r\n", "\n")
	if ajustes.sha256_text() != SHA_IMPORT:
		print("The kit import settings changed. Using the new import.")
		return scene
	if not FileAccess.file_exists(REFERENCIA):
		push_warning("The precision reference is missing. Using the GLB.")
		return scene
	var recurso := ResourceLoader.load(REFERENCIA, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
	if not recurso is PackedScene or not recurso.can_instantiate():
		push_warning("Could not load the precision reference. Using the GLB.")
		return scene
	print("Using the precision mesh reference.")
	var original: Node = recurso.instantiate()
	# The importer assigns subresource IDs when it serializes the scene.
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
