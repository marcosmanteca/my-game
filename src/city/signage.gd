extends RefCounted
## English wayfinding signs placed over the painted markings on the four ground tiles.

const FONT = preload("res://assets/fonts/BarlowCondensed-Black.ttf")
const SIGNS := [
	["POLICE", Vector2(-15.6, -21.4), Vector2(7.4, 1.65), 0.0],
	["EMERGENCY", Vector2(15.55, -21.55), Vector2(9.9, 1.65), 0.0],
	["FUEL", Vector2(-15.8, 21.65), Vector2(8.15, 1.7), 0.0],
	["WAREHOUSE", Vector2(15.55, 21.83), Vector2(8.3, 1.75), 0.0],
	["EVACUATION  >>", Vector2(-15.1, 1.4), Vector2(8.95, 1.25), 0.0],
	["EVACUATION  >>", Vector2(15.15, -1.32), Vector2(9.25, 1.3), PI],
	["EVACUATION  >>", Vector2(1.34, -15.85), Vector2(8.9, 1.25), PI / 2.0],
	["EVACUATION  >>", Vector2(-1.35, 15.92), Vector2(8.9, 1.25), -PI / 2.0],
	["DISTRICT", Vector2(0, -2.37), Vector2(3.9, 0.85), 0.0],
	["EXCLUSION ZONE", Vector2(0, 2.4), Vector2(6.32, 0.88), 0.0],
]

static func add_to(parent: Node3D) -> void:
	var signs := Node3D.new()
	signs.name = "EnglishSigns"
	parent.add_child(signs)
	var backing := StandardMaterial3D.new()
	backing.albedo_color = Color("303e43")
	backing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in SIGNS.size():
		var entry: Array = SIGNS[i]
		var point: Vector2 = entry[1]
		var dimensions: Vector2 = entry[2]
		var sign := MeshInstance3D.new()
		sign.name = "Sign%02d" % (i + 1)
		sign.position = Vector3(point.x, 0.006, point.y)
		sign.rotation.y = entry[3]
		sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var plate := PlaneMesh.new()
		plate.size = dimensions
		plate.material = backing
		sign.mesh = plate
		signs.add_child(sign)

		var label := Label3D.new()
		label.name = "Text"
		label.text = entry[0]
		label.font = FONT
		label.font_size = 64
		label.outline_size = 0
		label.modulate = Color("d7d1aa") if i < 4 else Color("d6bb84")
		var text_width := FONT.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		label.pixel_size = minf(dimensions.x * 0.88 / text_width, dimensions.y * 0.8 / 64.0)
		label.rotation.x = -PI / 2.0
		label.position.y = 0.004
		sign.add_child(label)
