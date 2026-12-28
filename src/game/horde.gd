extends RefCounted
const C = preload("res://src/game/catalog.gd")
const B = preload("res://src/game/ballistics.gd")

static func elegir(g) -> int:
	if g.evento == 3 and g.rng.randf() < 0.69: return 1
	var fila = C.OLEADAS[mini(g.ronda - 1, C.OLEADAS.size() - 1)]
	var i = g.rng.randi_range(0, 99)
	for j in range(fila.size()):
		i -= fila[j]
		if i < 0: return j
	return 0

static func entrada(g, r: float) -> Vector2:

	var centro = g.centro
	var radio = Vector2(g.ancho, g.alto) * 0.5 + Vector2.ONE * (1.15 + r)
	for k in range(52):
		var dir = Vector2.RIGHT.rotated(g.rng.randf_range(0, TAU))
		var d = minf(radio.x / maxf(0.001, absf(dir.x)), radio.y / maxf(0.001, absf(dir.y)))
		var p = centro + dir * (d + g.rng.randf_range(0.15, 4.6))
		if g.barrio.libre(p, r + 0.07) and p.distance_squared_to(g.pos) > 52: return p
	for k in range(120):
		var p = Vector2(g.rng.randf_range(-37, 37), g.rng.randf_range(-37, 37))
		if g.barrio.libre(p, r + 0.07) and (absf(p.x - centro.x) > radio.x or absf(p.y - centro.y) > radio.y): return p
	return Vector2(-36, 36) if g.pos.x > 0 else Vector2(36, 36)

static func crear(g, tipo: int, donde = null):
	if g.enemigos.size() >= C.TOPE_ACTIVOS: return null
	var a = C.ENEMIGOS[tipo]
	var radio = a[5]
	var p = entrada(g, radio) if donde == null else g.barrio.cerca_libre(donde, radio + 0.1)
	var mult = 1.0 + maxi(0, g.ronda - 5) * 0.045
	var salud = roundi(a[1] * mult)
	var speed = a[2] * minf(1.52, 1 + 0.012 * (g.ronda - 1)) * g.rng.randf_range(0.93, 1.08)
	g.ultimo_id += 1
	var z = {"uid": g.ultimo_id, "tipo": tipo, "p": p, "r": radio, "hp": salud, "max_hp": salud,
		"vel": speed, "dano": roundi(a[3] * (1 + 0.035 * maxi(0, g.ronda - 4))),
		"dir": p.direction_to(g.pos), "camino": p.direction_to(g.pos), "plan": 0.0,
		"estado": "andar", "t": 0.0, "total": 1.0, "cd": g.rng.randf_range(0.45, 1.45),
		"meta": p, "ataque": 0, "flash": 0.0, "ardiendo": 0.0, "tick": 0.3, "quemado_por": -1,
		"paso": g.rng.randf() * 6.28, "eco": g.rng.randf_range(2, 7), "atasco": 0.0, "ref": p,
		"desvio": Vector2.ZERO}
	g.enemigos.append(z)
	return z

static func estado(z: Dictionary, nombre: String, t: float):
	z.estado = nombre
	z.t = t
	z.total = t

static func preparar(g, z: Dictionary, d: float) -> bool:
	var tipo = z.tipo
	var vista = d < 12 and g.barrio.visible(z.p, g.pos)
	if !vista: return false
	var contacto = z.r + 0.64
	z.meta = g.pos
	if tipo == 3 and d < 1.6:
		estado(z, "estallar", 0.8)
		g.suena("grito", -10, 1.47)
	elif tipo == 4 and d > 2.1 and d < 8.5:
		estado(z, "escupir", 0.71)
	elif tipo == 7 and d < 9 and g.apoyos < 12:
		estado(z, "llamar", 1.24)
		g.suena("grito", -6, 0.9)
	elif tipo == 8 and d < 3.65:
		estado(z, "golpe", 0.98)
	elif tipo in [6, 8, 10] and d > 2.1 and d < 9 and (tipo != 10 or z.ataque % 2 == 0):
		estado(z, "cargar", 0.84 if tipo != 10 else 0.55)
		var dir = z.p.direction_to(g.pos)
		var cel = g.barrio.rayar(z.p, dir, minf(d + 2.55, 11.0), z.r - 0.001)
		z.meta = z.p + dir * maxf(0, cel - 0.02)
		z.ataque += 1
	elif tipo == 9 and d < 10:
		if z.ataque % 2 == 0: estado(z, "crias", 0.95)
		else: estado(z, "acido", 0.74)
		z.ataque += 1
	elif tipo == 10 and d < 9:
		z.meta = g.barrio.cerca_libre(g.pos, z.r)
		estado(z, "saltar", 0.73)
		z.ataque += 1
	elif d < contacto:
		estado(z, "morder", 0.21 if tipo == 1 else 0.38)
	else: return false
	z.dir = z.p.direction_to(z.meta)
	if z.dir.length_squared() < 0.2: z.dir = Vector2.DOWN
	return true

static func resolver(g, z: Dictionary):
	var tipo = z.tipo
	var cd = 1.0
	match z.estado:
		"morder":
			if z.p.distance_to(g.pos) < z.r + 0.95 and g.barrio.visible(z.p, g.pos):
				g.herir(z.dano, C.ENEMIGOS[tipo][0], z.p)
			cd = 0.85
		"estallar":
			z.hp = -1
			B.explotar(g, z.p, 2.55, 96, -1, 30)
			return
		"llamar":
			for i in range(2):
				if g.enemigos.size() >= C.TOPE_ACTIVOS or g.apoyos >= 12: break
				crear(g, 1)
				g.apoyos += 1
			g.informar("SCREAMER  •  Reinforcements incoming", 1.5)
			cd = 7.8
		"crias":
			for i in range(4):
				var lugar = z.p + Vector2.RIGHT.rotated(i * 1.57) * 1.5
				crear(g, 5, lugar)
				g.efecto("chispa", lugar, Vector2.ZERO, 0.42, 8)
			cd = 4.8
		"escupir", "acido":
			var num = 3 if tipo == 9 else 1
			for i in range(num):
				var p = g.barrio.cerca_libre(z.meta + z.dir.orthogonal() * (i - 1) * 2.65 if num == 3 else z.meta, 0.1)
				B.proyectil(g, z.p, p, 2, 0.48 + z.p.distance_to(p) * 0.044, 0)
			g.suena("grito", -13, 1.27)
			cd = 3.35
		"golpe", "saltar":
			var r = 3.6 if tipo == 8 else 2.44
			if z.estado == "saltar": z.p = z.meta
			if g.pos.distance_to(z.p) < r and g.barrio.visible(z.p, g.pos):
				g.herir(z.dano, C.ENEMIGOS[tipo][0], z.p)
			g.efecto("onda", z.p, Vector2.ZERO, 0.44, r)
			g.suena("explosion", -7, 0.7)
			g.temblor = 0.21
			cd = 1.95
		"cargar":
			estado(z, "carrera", 0.98)
			return
		"carrera": cd = 2.65
		"reposo":
			estado(z, "andar", 0)
			z.plan = 0
			return
	z.cd = cd
	estado(z, "reposo", 0.42 if tipo < 8 else 0.6)

static func actualizar(g, dt: float):
	var inicial = g.enemigos.size()
	for i in range(inicial):
		var z = g.enemigos[i]
		z.desvio = Vector2.ZERO

	for i in range(inicial - 1):
		var a = g.enemigos[i]
		for j in range(i + 1, inicial):
			var b = g.enemigos[j]
			var v: Vector2 = a.p - b.p
			var d2 = v.length_squared()
			if d2 > 2.95: continue
			var lim = a.r + b.r + 0.16
			if d2 < lim * lim:
				var d = sqrt(d2)
				var f = (v / d if d > 0.001 else Vector2.UP) * (lim - d) * 3.7
				a.desvio += f
				b.desvio -= f
	for i in range(inicial):
		var z = g.enemigos[i]
		if z.hp <= 0: continue
		z.flash = maxf(0, z.flash - dt)
		z.cd -= dt
		z.plan -= dt
		z.t -= dt
		z.eco -= dt
		if z.ardiendo > 0:
			z.ardiendo -= dt
			z.tick -= dt
			if z.tick <= 0:
				z.tick = 0.32
				B.impacto(g, z, 11, z.quemado_por)
				if z.hp <= 0: continue
		var d = g.pos.distance_to(z.p)
		if z.eco <= 0 and d < 6.9:
			z.eco = g.rng.randf_range(5.5, 10.5)
			if g.rng.randf() < 0.38: g.suena("grunido", -14 - d * 0.62, g.rng.randf_range(0.7, 1.27))
		if z.estado != "andar":
			if z.estado == "carrera":
				var p = z.p
				var paso = minf(13 * dt, z.p.distance_to(z.meta))
				z.p = g.barrio.mover(z.p, z.dir * paso, z.r)
				z.paso += paso * 3
				if g.pos.distance_to(z.p) < z.r + 0.5 and g.barrio.visible(z.p, g.pos):
					g.herir(z.dano, C.ENEMIGOS[z.tipo][0], z.p)
				if z.p.distance_to(z.meta) < 0.05 or p.distance_to(z.p) < 0.001: z.t = 0
			if z.t <= 0: resolver(g, z)
			if g.fase == "fin": return
			continue
		if z.cd <= 0 and preparar(g, z, d): continue
		if z.plan <= 0:
			z.camino = g.barrio.rumbo(z.p, g.pos, z.r)
			z.plan = g.rng.randf_range(0.11, 0.19) if d > 2.0 else 0.06
		var dir: Vector2 = z.camino
		if dir.length_squared() > 0.01:
			z.dir = z.dir.rotated(clampf(z.dir.angle_to(dir), - dt * 12.0, dt * 12.0))
		var movimiento = dir * z.vel * (0.77 if z.ardiendo > 0 else 1.0) + z.desvio
		if d < z.r + 0.41: movimiento = z.desvio * 0.45
		var antes = z.p
		z.p = g.barrio.mover(z.p, movimiento * dt, z.r)
		z.paso += z.p.distance_to(antes) * 4.65
		if z.p.distance_to(z.ref) > 0.42 or d < 1.3:
			z.ref = z.p
			z.atasco = 0.0
		else:
			z.atasco += dt
			if z.atasco > 3:
				var idx = g.barrio.celda(z.p)
				if idx >= 0: z.camino = z.p.direction_to(g.barrio.punto(idx))
				z.plan = 0.4
				z.atasco = 0.0
	for i in range(g.enemigos.size() - 1, -1, -1):
		if g.enemigos[i].hp <= 0: g.enemigos.remove_at(i)
