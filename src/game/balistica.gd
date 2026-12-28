extends RefCounted

const C = preload("res://src/game/catalogo.gd")

const EXPLOSIVO = -2

static func angulo_asistido(g, dir: Vector2, largo: float) -> Vector2:
	if !g.ayuda: return dir
	var elegido = dir
	var mejor = 0.16
	for z in g.enemigos:
		if z.hp <= 0: continue
		var v = z.p - g.pos
		var d = v.length()
		if d > largo or d < 0.01: continue
		var ang = absf(dir.angle_to(v))
		if ang < mejor and g.barrio.visible(g.pos, z.p):
			mejor = ang
			elegido = v / d
	return elegido

static func disparar(g):
	var id = g.arma
	var a = C.ARMAS[id]
	if g.cartuchos[id] <= 0:
		g.recargar()
		return
	g.cartuchos[id] -= 1
	g.tiros[id] += 1
	g.cadencia += a[4]
	g.culata = a[9]
	g.destello = 0.071
	g.temblor = maxf(g.temblor, a[9] * 0.26)
	if id != 6 or g.sonido_llama <= 0:
		g.suena(a[10], -4 if id != 6 else -10, g.rng.randf_range(0.94, 1.05) * a[11])
		if id == 6: g.sonido_llama = 0.44
	var base = angulo_asistido(g, g.mira, a[6])
	var perfora = (3 if id == 5 else 1) + (1 if g.especial == 6 else 0)
	var danio = a[3] * (1 + g.mejoras[1] * 0.15)
	var fuego = g.especial == 7 or id == 6
	if id == 6:
		for z in g.enemigos:
			var v = z.p - g.pos
			if v.length() < a[6] + z.r and (absf(v.angle_to(base)) < a[7] or v.length() < 1.12) and g.barrio.visible(g.pos, z.p):
				impacto(g, z, danio, id, true)
		for barril in g.barriles:
			var v = barril.p - g.pos
			if barril.hp > 0 and v.length() < a[6] and absf(v.angle_to(base)) < 0.32 and g.barrio.visible(g.pos, barril.p):
				barril.hp -= danio
				if barril.hp <= 0: explotar(g, barril.p, 3.8, 194, id)
		g.efecto("llama", g.pos, g.pos + base * g.barrio.rayar(g.pos, base, a[6]), 0.28, g.rng.randf() * 10)
	elif id == 7:
		var alcance = g.barrio.rayar(g.pos, base, a[6], 0.05)
		for z in g.enemigos:
			if z.hp <= 0: continue
			var v = z.p - g.pos
			var d = base.dot(v)
			if d > 0 and d < alcance and absf(base.cross(v)) < z.r + 0.24: alcance = d
		proyectil(g, g.pos, g.pos + base * maxf(0, alcance - 0.1), 3, 0.14 + alcance / 33.0, danio)
	else:
		g.efecto("casquillo", g.pos, g.mira.orthogonal() * g.rng.randf_range(0.55, 1.23), 0.5, id)
		for n in range(a[8]):
			var ang = g.rng.randf_range( - a[7], a[7])
			if a[8] > 1: ang = ((float(n) + g.rng.randf_range(0.06, 0.94)) / a[8] - 0.5) * a[7] * 2.0
			rayo(g, base.rotated(ang), a[6], danio, id, perfora, fuego)
	if id <= 5 and g.carga_especial > 0:
		g.carga_especial -= 1
		if g.carga_especial == 0: g.especial = 0
	if g.cartuchos[id] == 0: g.recargar()

static func rayo(g, dir: Vector2, largo: float, danio: float, id: int, perfora: int, fuego: bool):
	var limite = g.barrio.rayar(g.pos, dir, largo)
	var bidon = null
	for b in g.barriles:
		if b.hp <= 0: continue
		var v: Vector2 = b.p - g.pos
		var d = dir.dot(v)
		if d > 0.32 and d <= limite and absf(dir.cross(v)) < 0.355:
			limite = d
			bidon = b
	var objetivos = []
	for z in g.enemigos:
		if z.hp <= 0: continue
		var v: Vector2 = z.p - g.pos
		var d = dir.dot(v)
		if d >= - 0.04 and d <= limite and absf(dir.cross(v)) < z.r + 0.082:
			objetivos.append([d, z])
	if objetivos.size() > 1: objetivos.sort_custom( func(a, b): return a[0] < b[0])
	var n = 0
	for hit in objetivos:
		var z = hit[1]
		var dmg = danio * pow(0.84, n)
		if z.tipo == 2 and z.dir.dot( - dir) > 0.36 and perfora == 1:
			dmg *= 0.34
			g.efecto("chispa", z.p, - dir, 0.15, 4)
		impacto(g, z, dmg, id, fuego)
		n += 1
		if n >= perfora:
			limite = hit[0]
			bidon = null
			break
	if bidon != null:
		bidon.hp -= danio
		if bidon.hp <= 0: explotar(g, bidon.p, 3.8, 194, id)
	var fin = g.pos + dir * limite
	g.efecto("traza", g.pos + dir * minf(1.0, limite), fin, 0.097, 1 if fuego else 0, id)
	if n == 0 and limite < largo:
		g.efecto("chispa", fin, - dir, 0.18, 4)

static func impacto(g, z: Dictionary, cantidad: float, id: int, fuego: bool = false):
	if z.hp <= 0: return
	var n = maxi(1, roundi(cantidad))
	z.hp -= n
	if id >= 0 or id == EXPLOSIVO: g.confirmacion = 0.14
	if z.flash <= 0 or z.hp <= 0:
		g.efecto("impacto", z.p, z.dir, 0.53, n, z.tipo)
	z.flash = 0.092
	if fuego:
		z.ardiendo = 1.65
		z.quemado_por = id
	if z.hp <= 0:
		g.registrar(z, id)
		if z.tipo == 3:
			explotar(g, z.p, 2.52, 108, id, 22)

static func explotar(g, p: Vector2, r: float, dmg: float, id: int, propio: int = 19):
	r *= 1 + 0.2 * g.mejoras[4] if id >= 0 or id == EXPLOSIVO else 1
	g.efecto("explosion", p, Vector2.ZERO, 0.63, r)
	g.temblor = maxf(g.temblor, maxf(0, (1 - p.distance_to(g.pos) / 18) * 0.23))
	g.suena("explosion", -1 - clampf(p.distance_to(g.pos) - 5, 0, 20), g.rng.randf_range(0.83, 1.05))
	for b in g.barriles:
		if b.hp > 0 and b.p.distance_to(p) < r and g.barrio.visible(p, b.p):
			b.hp = 0
			explotar(g, b.p, 3.8, 194, id)
	for z in g.enemigos:
		if z.hp <= 0: continue
		var d = z.p.distance_to(p)
		if d < r + z.r and g.barrio.visible(p, z.p):
			impacto(g, z, dmg * (1 - minf(d / r, 1.0) * 0.62), id)
	if p.distance_to(g.pos) < r * 0.7 and g.barrio.visible(p, g.pos):
		g.herir(propio, "Explosión", p)

static func proyectil(g, p: Vector2, destino: Vector2, tipo: int, duracion: float, valor: float):
	g.proyectiles.append({"a": p, "b": destino, "tipo": tipo, "t": duracion, "d": duracion, "v": valor})

static func zona(g, p: Vector2, tipo: int, radio: float, t: float):
	if g.zonas.size() >= 26: g.zonas.pop_front()
	g.zonas.append({"p": p, "tipo": tipo, "r": radio, "t": t, "d": t, "tick": 0.1})
	g.efecto("chispa", p, Vector2.ZERO, 0.48, 10 if tipo == 0 else 12)

static func actualizar(g, dt: float):
	for i in range(g.proyectiles.size() - 1, -1, -1):
		var pr = g.proyectiles[i]
		pr.t -= dt
		if pr.t > 0: continue
		match pr.tipo:
			0: explotar(g, pr.b, 3.5, 238, EXPLOSIVO)
			1:
				zona(g, pr.b, 1, 2.75 * (1 + g.mejoras[4] * 0.2), 5.2)
				g.suena("fuego", -4, 0.87)
			2: zona(g, pr.b, 0, 1.75, 4.1)
			3: explotar(g, pr.b, 3.1, pr.v, 7)
		g.proyectiles.remove_at(i)
	for i in range(g.minas.size() - 1, -1, -1):
		var m = g.minas[i]
		m.t -= dt
		if m.t > 0: continue
		for z in g.enemigos:
			if z.hp > 0 and z.p.distance_squared_to(m.p) < 1.9 and g.barrio.visible(m.p, z.p):
				g.minas.remove_at(i)
				explotar(g, m.p, 3.63, 315, EXPLOSIVO)
				break
	for i in range(g.zonas.size() - 1, -1, -1):
		var s = g.zonas[i]
		s.t -= dt
		s.tick -= dt
		if s.tick <= 0:
			s.tick = 0.33
			if g.pos.distance_to(s.p) < s.r and g.barrio.visible(s.p, g.pos):
				g.herir(8 if s.tipo == 0 else 6, "Ácido" if s.tipo == 0 else "Incendio", s.p)
			if s.tipo == 1:
				for z in g.enemigos:
					if z.hp > 0 and z.p.distance_to(s.p) < s.r + z.r and g.barrio.visible(s.p, z.p): impacto(g, z, 39, EXPLOSIVO, true)
		if s.t <= 0: g.zonas.remove_at(i)
