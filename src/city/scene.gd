extends Node3D

const KIT = preload("res://assets/models/kit.glb")
const C = preload("res://src/game/catalog.gd")
const ANG = deg_to_rad(76.5)
const PISO = sin(ANG)
const ALTURA = cos(ANG)
const SUELO = [
	preload("res://assets/world/ground00.webp"), preload("res://assets/world/ground10.webp"),
	preload("res://assets/world/ground01.webp"), preload("res://assets/world/ground11.webp")]
var piezas = {}
var lotes = {}
var usados = {}
var estaticos: Node3D
var cam: Camera3D
var entorno: Environment
var sol: DirectionalLight3D
var silueta: StandardMaterial3D
var humo: StandardMaterial3D
var listo = false
var nivel = 1
var metros = 45.57
var origen = Vector2.ZERO
var tam = Vector2(1280, 720)
var vista = Rect2()
var sangre = true
var giro = 0.0
var kit_fuente: Node
var estadistica_material: ShaderMaterial
var edificio: ShaderMaterial

func preparar(barrio):
	if listo: return
	listo = true
	kit_fuente = KIT.instantiate()
	for child in kit_fuente.find_children("*", "MeshInstance3D", true, false):
		piezas[str(child.name)] = child.mesh
	kit_fuente.free()
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = C.ALTO
	cam.near = 0.1
	cam.far = 90
	cam.rotation.x = - ANG
	add_child(cam)
	cam.current = true
	entorno = Environment.new()
	entorno.background_mode = Environment.BG_COLOR
	entorno.background_color = Color("111b21")
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color("d4e5f3")
	entorno.ambient_light_energy = 0.62
	entorno.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	cam.environment = entorno
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-51, -42, 0)
	sol.light_color = Color("ffeed5")
	sol.light_energy = 1.04
	sol.shadow_enabled = false
	add_child(sol)
	estadistica_material = ShaderMaterial.new()
	estadistica_material.shader = preload("res://src/city/paint.gdshader")
	estadistica_material.set_shader_parameter("intensidad", 1.14)
	edificio = estadistica_material.duplicate()
	edificio.set_shader_parameter("calle", true)
	edificio.set_shader_parameter("intensidad", 1.0)
	estaticos = Node3D.new()
	add_child(estaticos)
	for i in range(4):
		var plano = PlaneMesh.new()
		plano.size = Vector2(44, 44)
		var piso = StandardMaterial3D.new()
		piso.albedo_texture = SUELO[i]
		piso.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		piso.texture_repeat = false
		plano.material = piso
		var objeto = MeshInstance3D.new()
		objeto.mesh = plano
		estaticos.add_child(objeto)
		objeto.position = Vector3(-22 + 44 * (i % 2), 0, -22 + 44 * (i / 2))
	for pr in barrio.props:
		var obj = MeshInstance3D.new()
		obj.mesh = piezas[pr.model + str(int(pr.style))]
		obj.material_override = edificio
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		estaticos.add_child(obj)
		obj.position = Vector3(pr.x, 0.012, pr.z)
		obj.rotation_degrees.y = pr.yaw

	preload("res://src/city/signage.gd").add_to(estaticos)

	var sombra = PlaneMesh.new()
	sombra.size = Vector2(1, 1)
	var grad = Gradient.new()
	grad.offsets = PackedFloat32Array([0, 0.52, 0.79, 1])
	grad.colors = PackedColorArray([Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.81), Color(1, 1, 1, 0.43), Color(1, 1, 1, 0)])
	var tex = GradientTexture2D.new()
	tex.width = 96
	tex.height = 96
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0)
	silueta = StandardMaterial3D.new()
	silueta.albedo_texture = tex
	silueta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silueta.vertex_color_use_as_albedo = true
	silueta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silueta.cull_mode = BaseMaterial3D.CULL_DISABLED
	piezas["sombra"] = sombra
	piezas["luz"] = sombra
	humo = silueta.duplicate()
	humo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	for key: String in piezas:
		if key.begins_with("z"): lote(key, 98 if key == "zleg" else 48)
		elif key in ["sombra", "luz"]: lote(key, 198)
		elif key in ["bidon", "caja", "mina"]: lote(key, 90)
		elif key.begins_with("gun"): lote(key, 24)
		elif key in ["pecho", "casco", "brazoL", "brazoR", "botaL", "botaR", "musloL", "musloR"]: lote(key, 1)

func lote(key: String, n: int):
	var grupo = MultiMeshInstance3D.new()
	var multi = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = piezas[key]
	multi.instance_count = n
	multi.visible_instance_count = 0
	grupo.multimesh = multi
	grupo.material_override = silueta if key == "sombra" else (humo if key == "luz" else estadistica_material)
	grupo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grupo.custom_aabb = AABB(Vector3(-48, -2, -48), Vector3(96, 10, 96))
	add_child(grupo)
	lotes[key] = multi
	usados[key] = 0

func pieza(key: String, tr: Transform3D, col: Color = Color.WHITE):
	var m: MultiMesh = lotes[key]
	var idx: int = usados[key]
	if idx >= m.instance_count: return
	m.set_instance_transform(idx, tr)
	m.set_instance_color(idx, col)
	usados[key] = idx + 1

func mancha(p: Vector2, w: float, h: float, col: Color, luz: bool = false, a: float = 0.0):
	var tr = Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3(w, 1, h)), Vector3(p.x, 0.033 if luz else 0.025, p.y))
	pieza("luz" if luz else "sombra", tr, col)

func sombra(p: Vector2, s: float):
	mancha(p + Vector2(0.23, 0.17) * s, 1.52 * s, 0.97 * s, Color(0.005, 0.014, 0.017, 0.84), false, - 0.56)

func configurar(calidad: int):
	nivel = calidad
	if !is_inside_tree(): return
	var vp = get_viewport()
	vp.scaling_3d_scale = [0.7, 0.9, 1.0][calidad]
	vp.msaa_3d = Viewport.MSAA_2X if calidad == 2 else Viewport.MSAA_DISABLED

func plano(p: Vector2, altura: float = 0.0) -> Vector2:
	var v = p - origen
	return tam * 0.5 + Vector2(v.x, v.y * PISO - altura * ALTURA) * metros

func desde_pantalla(p: Vector2) -> Vector2:
	var v = (p - tam * 0.5) / metros
	return origen + Vector2(v.x, v.y / PISO)

func actualizar(g, screen: Vector2, dt: float, t: float, vibracion: bool, reset: bool = false):
	if !listo: preparar(g.barrio)
	tam = screen
	metros = tam.y / C.ALTO
	var ext = Vector2(tam.x / metros, C.ALTO / PISO)
	if ext.x > 42:
		metros = tam.x / 42
		ext = Vector2(42, tam.y / (metros * PISO))
	cam.size = tam.y / metros
	var limite = Vector2(41.8, 41.8) - ext * 0.5
	var punto = (g.pos + g.mira * 0.79 + g.velocidad * 0.065).clamp( - limite, limite)
	g.centro = punto if reset else g.centro.lerp(punto, 1 - exp(-10 * dt))
	g.ancho = ext.x
	g.alto = ext.y
	origen = g.centro
	if vibracion: origen += Vector2(sin(t * 164), cos(t * 123)) * g.temblor
	cam.position = Vector3(origen.x, 40 * PISO, origen.y + 40 * ALTURA)
	vista = Rect2(origen - ext * 0.5, ext).grow(2.0)
	for k in usados: usados[k] = 0
	for b in g.barriles:
		if b.hp <= 0 or !vista.has_point(b.p): continue
		pieza("bidon", Transform3D(Basis.IDENTITY, Vector3(b.p.x, 0.02, b.p.y)))
		sombra(b.p, 0.85)
	for ob in g.botines:
		var p: Vector2 = ob.p
		if !vista.has_point(p): continue
		if ob.tipo == 0:
			var a = 0.49 + 0.16 * sin(t * 1.52 + ob.uid)
			pieza("gun" + str(ob.id), Transform3D(Basis(Vector3.UP, a).rotated(Vector3.FORWARD, PI * 0.5).scaled_local(Vector3(1.13, 1.13, 1.13)), Vector3(p.x, 0.41 + 0.07 * sin(3 * t), p.y)))
		elif ob.tipo == 8:
			pieza("caja", Transform3D(Basis(Vector3.UP, 0.23), Vector3(p.x, 0, p.y)))
		mancha(p, 0.95, 0.78, Color(0.01, 0.015, 0.022, 0.7))
	for m in g.minas: pieza("mina", Transform3D(Basis.IDENTITY, Vector3(m.p.x, 0.02, m.p.y)))
	for z in g.cadaveres:
		if vista.has_point(z.p) and sangre:
			var f = minf(1.0, z.t)
			mancha(z.p, 1.43, 1.19, Color(0.19, 0.012, 0.014, 0.89 * f))
			mancha(z.p + z.dir * 0.48, 0.86, 0.54, Color(0.24, 0.025, 0.02, 0.72 * f))
	for s in g.zonas:
		mancha(s.p, s.r * 2.35, s.r * 2.35, Color(0.46, 0.79, 0.05, 0.67) if s.tipo == 0 else Color(0.99, 0.23, 0.012, 0.81), true)
	for z in g.enemigos:
		if vista.has_point(z.p): infectado(z, t)
	soldado(g, t)
	if nivel > 0:
		for j in [-1, 1]:
			for k in [-1, 1]:
				var p = Vector2(j * 6, k * 6)
				if vista.has_point(p):
					mancha(p + Vector2(0.43, 0), 3.7, 3.8, Color(1, 0.5, 0.23, 0.28) if j == k else Color(0.35, 0.76, 1, 0.21), true)
					mancha(p + Vector2(0.33, - 0.1), 0.79, 0.65, Color(1, 0.84, 0.48, 0.86), true)
		for f in g.fx:
			if f.tipo == "explosion": mancha(f.p, f.v * 3, f.v * 3, Color(1, 0.46, 0.05, 0.83 * f.t / f.d), true)
	for k in usados:
		var m: MultiMesh = lotes[k]
		m.visible_instance_count = usados[k]

func soldado(g, t: float):
	var a = - g.mira.angle() - PI * 0.5
	var v: Vector2 = g.velocidad
	var pelvis = a
	var running = g.corriendo
	if v.length_squared() > 0.13:
		var objetivo = - v.angle() - PI * 0.5
		if g.mira.dot(v.normalized()) < - 0.35: objetivo += PI
		pelvis = lerp_angle(a, objetivo, running)
	var p: Vector2 = g.pos
	var slide = minf(g.slide * 6, 1)
	var paso = g.paso
	var bob = absf(sin(paso)) * 0.036 * running + 0.011 * sin(3.2 * t)
	var base = Transform3D(Basis(Vector3.UP, pelvis).scaled_local(Vector3.ONE * 1.14), Vector3(p.x, 0.95 + bob - slide * 0.48, p.y))
	sombra(p, 1.08)
	var color = Color.WHITE
	if g.inmu > 0 and g.slide == 0 and sin(t * 35) > 0.42: color = Color(1, 0.53, 0.44)
	for i in [-1, 1]:
		var lado = "L" if i < 0 else "R"
		var fase = sin(paso) * running * i
		if v.dot(g.mira) < - 0.4: fase *= -1
		var f = lerpf(0.18 + fase * 0.74, 1.16 + i * 0.25, slide)
		var tr = base.translated_local(Vector3(i * 0.171, 0, 0)).rotated_local(Vector3.RIGHT, f)
		pieza("muslo" + lado, tr, color)
		var rodilla = tr.translated_local(Vector3(0.013 * i, - 0.37, - 0.048))
		rodilla = rodilla.rotated_local(Vector3.RIGHT, - 0.32 - 0.79 * running * maxf(0, cos(paso) * i) - slide * 0.39)
		pieza("bota" + lado, rodilla, color)
	var agacha = 0.0
	if g.recarga > 0: agacha = sin(g.recarga / g.recarga_total * PI)
	var cuerpo = Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3.ONE * 1.14), base.origin).rotated_local(Vector3.RIGHT, - 0.1 - running * 0.136 + slide * 0.73 + g.culata * 0.3)
	pieza("pecho", cuerpo, color)
	pieza("casco", cuerpo.translated_local(Vector3(0, 0.697, - 0.073)).rotated_local(Vector3.RIGHT, - 0.048 - agacha * 0.38), color)
	for i in [-1, 1]:
		pieza("brazo" + ("L" if i < 0 else "R"), cuerpo.rotated_local(Vector3.RIGHT, 0.11 + g.culata - 0.18 * agacha).translated_local(Vector3(0, 0, g.culata + 0.19 * agacha)), color)
	var gun = cuerpo.translated_local(Vector3(0.112, 0.435, - 0.477 + g.culata + 0.126 * agacha))
	gun = gun.rotated_local(Vector3.RIGHT, 0.1 + g.culata * 0.62 + 0.65 * agacha).rotated_local(Vector3.UP, 0.71 * agacha)
	pieza("gun" + str(g.arma), gun)
	if g.destello > 0: mancha(p + g.mira * 1.23, 2.4, 2.4, Color(0.99, 0.53, 0.08, 0.56), true)

func infectado(z: Dictionary, t: float):
	var s: float = C.ENEMIGOS[z.tipo][6]
	var p: Vector2 = z.p
	var a = - z.dir.angle() - PI * 0.5
	var corre = z.estado in ["andar", "carrera"]
	var f = sin(z.paso) if corre else 0.06 * cos(t * 5)
	var doblado = 0.14 if z.tipo != 5 else 1.01
	var ataque = 0.0
	if z.estado in ["morder", "golpe", "saltar", "estallar", "llamar", "crias", "cargar", "escupir", "acido"]:
		ataque = sin(PI * z.t / z.total)
		doblado += 0.32 * ataque
	var h = 0.74 if z.tipo != 5 else 0.39
	if z.estado == "saltar" and z.t < z.total * 0.62:
		var r = 1 - z.t / (z.total * 0.62)
		p = z.p.lerp(z.meta, r)
		h += sin(r * PI) * 1.5
	var col = Color.WHITE
	if z.flash > 0.0: col = Color(1.0, 0.38, 0.35, 1)
	elif z.ardiendo > 0: col = Color(1, 0.58, 0.23)
	sombra(p, s)
	var base = Transform3D(Basis(Vector3.UP, a).scaled_local(Vector3.ONE * s), Vector3(p.x, s * (h + 0.047 * absf(f)), p.y))
	var torso = base.rotated_local(Vector3.RIGHT, - doblado)
	torso = torso.rotated_local(Vector3.FORWARD, 0.11 * f + 0.024 * sin(t * 3 + z.uid))
	var id = str(z.tipo)
	pieza("zbody" + id, torso, col)
	for i in [-1, 1]:
		var cadera = base.translated_local(Vector3(0.147 * i, 0, 0)).rotated_local(Vector3.RIGHT, ( - 0.94 if z.tipo == 5 else 0) + f * 0.62 * i)
		pieza("zleg", cadera, col)
		var brazo = torso.translated_local(Vector3(0.334 * i, 0.405, - 0.134)).rotated_local(Vector3.RIGHT, 0.04 - 0.39 * f * i + ataque * 0.72)
		brazo = brazo.rotated_local(Vector3.UP, ( - 0.103 - 0.17 * f) * i)
		pieza("zarm" + id + ("L" if i < 0 else "R"), brazo, col)
