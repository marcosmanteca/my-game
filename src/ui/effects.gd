extends "res://src/ui/drawing.gd"
const MASCARA = preload("res://assets/ui/vignette.png")
const HUMO = preload("res://assets/ui/smoke.png")
const ASCUA = preload("res://assets/ui/ember.png")
const FULGOR = preload("res://assets/ui/glow.png")
var e
var u = 45.57
var reloj = 0.0
var reducido = false

func efectos():
	e = m.mundo
	u = e.metros
	reloj = m.animacion
	reducido = m.perfil.ajustes.calidad == 0
	efectos_zonas()
	efectos_objetos()
	efectos_enemigos()
	efectos_tiros()
	efectos_atmosfera()
	efectos_guia()

func anillo(p: Vector2, r: float, c: Color, porcentaje: float):
	draw_circle(p, r, Color(c, 0.13))
	aro(p, r, Color(c, 0.9), 1.9)
	aro(p, r * clampf(porcentaje, 0.01, 1), Color(c, 0.68), 2.7)
	for i in range(4):
		var dir = Vector2.RIGHT.rotated(i * PI * 0.5)
		draw_line(p + dir * (r - 5), p + dir * (r + 4), c, 2, true)

func particula(tex: Texture2D, p: Vector2, radio: float, c: Color, alto: float = 1.0):
	if radio <= 0.3 or c.a <= 0.005: return
	var v = Vector2(radio, radio * alto)
	draw_texture_rect(tex, Rect2(p - v, v * 2), false, c)

func efectos_zonas():
	for z in g.zonas:
		var p = e.plano(z.p)
		if !Rect2(Vector2.ZERO, size).grow(z.r * u + 25).has_point(p): continue
		var c = Color("c5ee4c") if z.tipo == 0 else NARANJA
		var alfa = minf(1.0, z.t * 1.6)
		aro(p, z.r * u, Color(c, alfa * 0.62), 1.7)
		for j in range(9 if reducido else 19):
			var t0 = fmod(j * 0.657 + reloj * 1.3, 1.0)
			var q = p + Vector2.RIGHT.rotated(j * 1.467) * u * z.r * (0.14 + 0.79 * fmod(j * 0.37, 1.0))
			var taman = 6 * (1 - t0) + 2
			if z.tipo == 1:
				q += Vector2(sin(j + t0 * 6) * 4, - t0 * 31)
				particula(ASCUA, q, taman * 2.7, Color(1, 0.28 + 0.52 * (1 - t0), 0.06, alfa * 0.94), 1.6)
				if !reducido: particula(FULGOR, q, taman * 4.3, Color(1, 0.62, 0.05, alfa * 0.6))
			else:
				draw_circle(q, taman, Color(c, 0.32 * alfa))
				aro(q, taman, Color(c, 0.68 * alfa), 1.2)
	for pr in g.proyectiles:
		var f = 1 - pr.t / pr.d
		var p = e.plano(pr.a.lerp(pr.b, f), 1.1 * (1 - f) + 2.46 * sin(f * PI))
		var destino = e.plano(pr.b)
		var c = [AMBAR, NARANJA, Color("d4ef57"), ROJO][pr.tipo]
		anillo(destino, [3.5, 2.75, 1.75, 3.1][pr.tipo] * u * (1 if pr.tipo == 2 else (1 + 0.2 * g.mejoras[4])), c, f)
		draw_circle(p, 8, TINTA)
		draw_circle(p, 5, c)
		linea(p.x - 4, p.y - 4, p.x + 2, p.y - 2, BLANCO, 2)
	for mina in g.minas:
		var p = e.plano(mina.p)
		aro(p, 15, Color(NARANJA, 0.71), 1.5)
		draw_circle(p, 3, Color(1, 0.26, 0.12, 0.58 + 0.35 * sin(t * 12)))
	if ctrl.apuntando and g.nadas[g.tipo_granada] > 0:
		var a = e.plano(g.pos, 1.1)
		var b = e.plano(ctrl.objetivo if g.tipo_granada != 2 else g.pos)
		var rad = [3.5, 2.75, 3.63][g.tipo_granada] * (1 + g.mejoras[4] * 0.2) * u
		anillo(b, rad, AMBAR, 0.99)
		icono("mira", b, 31, BLANCO)
		for i in range(1, 16):
			var f = i / 16.0
			draw_circle(a.lerp(b, f) + Vector2(0, -37 * sin(f * PI)), 2.3, BLANCO)

func efectos_objetos():
	for item in g.botines:
		var pos: Vector2 = item.p
		var p = e.plano(pos)
		if !e.vista.has_point(pos) or p.x < 12 or p.x > w - 12 or p.y < 15 or p.y > h - 15:
			if item.tipo == 8: marcador(p, AMBAR, "caja")
			continue
		var k = item.tipo
		var c = [AMBAR, MAR, MENTA, MENTA, Color("83bfff"), NARANJA, MORADO, ROJO, AMBAR][k]
		var ico = ["arma", "balas", "vida", "vida", "escudo", ["bomba", "fuego", "mina"][item.id if k == 5 else 0], "balas", "fuego", "caja"][k]
		var pulso = 0.47 + 0.12 * sin(reloj * 3.1 + item.uid)
		var r = 18 if k != 8 else 25
		if k == 8:
			var alto = minf(p.y, 146)
			for i in range(8):
				linea(p.x - i, p.y, p.x - i, p.y - alto, Color(c, 0.18 - 0.019 * i), 2)
				linea(p.x + i, p.y, p.x + i, p.y - alto, Color(c, 0.18 - 0.019 * i), 2)
		if k == 0 or k == 8:
			var a = Vector2(0, -31 + 2.55 * sin(reloj * 3.5 + item.uid))
			aro(p, 22, Color(c, pulso), 1.7)
			p += a
		if k == 3: r = 14
		if pos.distance_to(g.pos) > 0.7:
			draw_circle(p, r + 5, Color(c, 0.12))
			draw_circle(p, r, Color(0.032, 0.067, 0.077, 0.9))
			aro(p, r, c, 1.6)
			icono(ico, p, r * 1.22, c, - 0.4 if k == 0 else 0)
			if k in [0, 8] and item != g.objetivo_arma:
				var s = C.botin_nombre(item).to_upper()
				var ww = BOLD.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 17
				caja(p.x - ww * 0.5, p.y - 46, ww, 23, Color(0.031, 0.055, 0.064, 0.83))
				texto(s, p.x, p.y - 35, 16, c, BOLD, 1)
			elif item == g.cerca:
				var s = C.botin_nombre(item)
				var ww = BOLD.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 15
				caja(p.x - ww * 0.5, p.y - 45, ww, 23, CRISTAL)
				texto(s, p.x, p.y - 34, 17, c, BOLD, 1)
	if g.baliza != null:
		var b = e.plano(g.baliza.p)
		if Rect2(iz + 30, arriba + 95, w - 2 * iz - 60, h - 2 * arriba - 209).has_point(b):
			aro(b, 31 + 3 * sin(t * 5), MAR, 2.1)
			for i in range(4):
				var v = Vector2.RIGHT.rotated(i * PI * 0.5)
				draw_line(b + v * 26, b + v * 38, MAR, 2.25, true)
		else:
			marcador(b, MAR, "mapa")

func marcador(q: Vector2, c: Color, ic: String = ""):
	var dir = (q - size * 0.5).normalized()
	var dist = minf((w * 0.5 - iz - 31) / maxf(0.001, absf(dir.x)), (h * 0.5 - arriba - 42) / maxf(0.001, absf(dir.y)))
	var p = size * 0.5 + dir * dist
	if absf(p.x - w * 0.5) < 186: p.y = clampf(p.y, arriba + 116, h - arriba - 133)
	if p.x < iz + 300 or p.x > w - iz - 309: p.y = clampf(p.y, arriba + 118, h - arriba - 240)
	var n = dir.orthogonal()
	var a = p + dir * 11
	var l = p - dir * 3 + n * 7
	var r = p - dir * 3 - n * 7
	pol([a.x, a.y, l.x, l.y, r.x, r.y], c)
	if ic != "":
		draw_circle(p - dir * 21, 16, CRISTAL)
		icono(ic, p - dir * 21, 21, c)

func efectos_enemigos():
	var ultimo = g.salieron >= C.cupo(g.ronda) and g.enemigos.size() <= 4
	for z in g.enemigos:
		var p = e.plano(z.p)
		if !e.vista.has_point(z.p) or p.x < 4 or p.y < 4 or p.x > w - 5 or p.y > h - 5:
			if z.tipo >= 8 or ultimo: marcador(p, ROJO, "bajas" if z.tipo >= 8 else "")
			continue
		var col = Color(C.ENEMIGOS[z.tipo][7])
		var radio = z.r * u
		if z.hp < z.max_hp and z.tipo < 8:
			var a = e.plano(z.p, 2.0)
			var y = a.y - radio - 12
			var an = radio * 1.65 + 9
			caja(a.x - an * 0.5 - 1, y - 1, an + 2, 6, Color(0.023, 0.043, 0.044, 0.89))
			caja(a.x - an * 0.5, y, an * clampf(z.hp / float(z.max_hp), 0, 1), 3.7, ROJO)
		if z.estado != "andar":
			var f = 1 - z.t / z.total
			match z.estado:
				"estallar": anillo(p, u * 2.52, ROJO, f)
				"morder":
					aro(p, radio + 9, Color(ROJO, 0.74), 2.5, z.dir.angle() - 0.8, z.dir.angle() + 0.8)
				"cargar":
					var v = e.plano(z.meta)
					var n = z.dir.orthogonal() * (radio + 8)
					var pts = PackedVector2Array([p + n, v + n, v - n, p - n])
					if p.distance_to(v) > 1:
						draw_colored_polygon(pts, Color(ROJO, 0.18))
						draw_line(p + n, v + n, ROJO, 2)
						draw_line(p - n, v - n, ROJO, 2)
						draw_line(p, p.lerp(v, f), Color(ROJO, 0.32), 2 * radio)
				"golpe": anillo(p, 3.6 * u, ROJO, f)
				"saltar": anillo(e.plano(z.meta), 2.44 * u, ROJO, f)
				"llamar", "crias":
					aro(p, u * (0.65 + f), Color(col, 1 - f), 4)
					aro(p, u * (0.48 + f), Color(col, 1 - f * 0.73), 2)
				"escupir", "acido": anillo(e.plano(z.meta), u * 1.75, col, 0.26 * f)
		if z.ardiendo > 0:
			for i in range(5):
				var r = fmod(t * 3 + i * 0.2, 1.0)
				var centro = p + Vector2(sin(i * 7 + 2) * radio, - u * 0.96 * r)
				particula(ASCUA, centro, 13 * (1 - r) + 6, Color(1, 0.32 + 0.44 * r, 0.05, 1 - r), 1.4)

func efectos_tiros():
	for f in g.fx:
		var a = e.plano(f.p)
		if f.tipo != "traza" and f.tipo != "llama" and !Rect2(Vector2.ZERO, size).grow(f.v * u if f.tipo == "explosion" else 112).has_point(a): continue
		var b = e.plano(f.q)
		var resto = f.t / f.d
		var n = 1 - resto
		match f.tipo:
			"traza":
				var y = Vector2(0, -13)
				var color = AMBAR if f.v == 0 else ROJO
				if f.id == 5: color = MAR
				var origen = (a + y).lerp(b + y, n * 0.94)
				if !reducido: draw_line(origen, b + y, Color(color, 0.31 * resto), 5, true)
				draw_line(origen, b + y, Color(1, 0.89, 0.61, resto), 1.86, true)
			"baja", "impacto":
				var baja = f.tipo == "baja"
				if baja and e.sangre:
					for j in range(6 if reducido else 13):
						var v = Vector2.RIGHT.rotated(j * 28.5 + f.q.angle()) * (0.28 + fmod(j * 0.45, 1.0)) * u
						draw_line(a + v * n * 0.44, a + v * n * 0.69, Color(0.56, 0.064, 0.043, resto * 0.87), 3 + fmod(j * 6.37, 3), true)
				if baja or m.perfil.ajustes.numeros:
					var v = ("+" if baja else "") + str(int(f.v))
					var oy = a.y - (42 if baja else 19) - n * 38
					var ox = a.x + (14 if baja else -9)
					var col = AMBAR if baja else BLANCO
					var sz = 22 if baja else 18
					texto(v, ox + 1, oy + 1, sz, Color(0.01, 0.02, 0.02, resto), BLACK, 1)
					texto(v, ox, oy, sz, Color(col, minf(1, resto * 2.8)), BOLD, 1)
			"explosion":
				var r = f.v * u
				particula(FULGOR, a, r * minf(1.4, n * 6 + 0.33), Color(1, 0.52, 0.08, pow(resto, 2) * 0.93))
				aro(a, r * (1 - pow(resto, 4)), Color(1, 0.82, 0.59, resto * 0.67), 2.7)
				for i in range(10 if reducido else 24):
					var d = Vector2.RIGHT.rotated(i * 3.58)
					var k = fmod(i * 0.274, 1.0)
					var punto = a + d * r * (0.1 + k * 0.93) * (1 - resto * resto)
					var col = Color(1, 0.32 + k * 0.53, 0.063 + k * 0.14, resto)
					particula(ASCUA, punto, r * (0.18 + k * 0.32) * resto, col)
					if n > 0.18: particula(HUMO, punto - Vector2(0, n * 29), r * 0.51 * n, Color(0.115, 0.12, 0.13, resto * 0.9))
					if k > 0.53 and n < 0.78:
						draw_line(punto + d * r * 0.18, punto + d * r * (0.18 + 0.28 * resto), Color(1, 0.67, 0.23, resto), 2.1, true)
				particula(FULGOR, a, r * resto * 0.94, Color(1, 0.96, 0.78, resto))
			"chispa":
				for j in range(int(f.v)):
					var dir = Vector2.RIGHT.rotated(j * 4.3 + f.p.x)
					draw_line(a + dir * n * 15, a + dir * (n * 29 + 4), Color(1, 0.75, 0.32, resto), 2.2, true)
			"casquillo":
				if !reducido:
					var p = a + f.q * n * u - Vector2(0, 22 * sin(n * PI))
					draw_line(p, p + Vector2.RIGHT.rotated(n * 12) * 5, Color(0.99, 0.74, 0.32, resto), 2.7)
			"llama":
				for i in range(8):
					var v = a + (b - a).rotated(sin(f.v * 15 + i) * 0.26) * minf(1.0, n * 1.26 + float(i) / 18.0)
					particula(ASCUA, v - Vector2(0, 10), u * (0.28 + n * 0.38), Color(1, 0.33 + resto * 0.5, 0.07, 0.66 * resto))
			"onda":
				aro(a, u * f.v * n, Color(0.98, 0.87, 0.61, resto), 6 * resto)
			"deslizar":
				for i in range(2):
					var p = f.q.orthogonal() * (i - 0.5) * 16
					draw_line(a + p, e.plano(g.pos) + p, Color(0.79, 0.85, 0.85, 0.39 * resto), 2, true)
			"dano":
				var dir = a.angle_to_point(b)
				aro(a, 61, Color(ROJO, resto), 5, dir - 0.42, dir + 0.42)

func efectos_atmosfera():
	if g.evento == 1:

		var centro = e.plano(g.pos + g.mira * 0.72)
		var r = 5.1 * u
		caja(0, 0, w, h, Color(0.012, 0.029, 0.055, 0.17))
		for i in range(40):
			var d1 = Vector2.RIGHT.rotated(i * TAU / 40.0)
			var d2 = Vector2.RIGHT.rotated((i + 1) * TAU / 40.0)
			var pts = PackedVector2Array([centro + d1 * r, centro + d2 * r, centro + d2 * w * 2, centro + d1 * w * 2])
			draw_colored_polygon(pts, Color(0.005, 0.016, 0.029, 0.71))
		aro(centro, r, Color(0.74, 0.87, 0.94, 0.13), 4.3)
	elif g.evento == 2:
		caja(0, 0, w, h, Color(0.69, 0.78, 0.81, 0.21))
		for j in range(12):
			var x = fmod(t * (11 + j) + j * 149, w + 434) - 217
			particula(HUMO, Vector2(x, h * fmod(j * 0.27, 1)), 334, Color(0.73, 0.83, 0.85, 0.17), 0.68)
	if !reducido:
		var n = 62 if m.perfil.ajustes.calidad == 2 else 32
		for i in range(n):
			var a = Vector2(fposmod(i * 129.383 - t * 86, w), fmod(i * i * 13.4 + t * (319.0 + i * 2.6), h))
			draw_line(a, a + Vector2(-2, 10), Color(0.79, 0.88, 0.92, 0.17), 1.0)
	draw_texture_rect(MASCARA, Rect2(0, 0, w, h), false)
	if g.impactos > 0 or g.vida <= 25:
		var fuerza = maxf(g.impactos, 0.25 + 0.14 * sin(t * 5) if g.vida <= 25 else 0)
		var color = Color(0.84, 0.079, 0.049, 0.46 * fuerza)
		for i in range(5):
			draw_rect(Rect2(i * 4, i * 4, w - i * 8, h - i * 8), Color(color, color.a * (1 - i * 0.19)), false, 6)
		caja(0, 0, w, h, Color(0.69, 0, 0, 0.08 * fuerza))

func efectos_guia():
	var p = e.plano(g.pos)
	var aim = g.mira
	var dir = Vector2(aim.x, aim.y * e.PISO).normalized()
	var a = dir.angle()
	var arr = p + dir * u * 0.88
	aro(p, u * 0.66, Color(1, 1, 1, 0.39), 1.25, a + 0.92, a + TAU - 0.92)
	var longitud = g.barrio.rayar(g.pos, aim, minf(C.ARMAS[g.arma][6], 9.5))
	var y = Vector2(0, -13)
	var boca = e.plano(g.pos + aim * minf(1.21, longitud), 1.21)
	var fin = e.plano(g.pos + aim * longitud, 1.21)
	if g.slide <= 0 and longitud > 1.3:
		draw_line(boca, fin, Color(1, 0.95, 0.8, 0.21), 1.3, true)
		var n = dir.orthogonal()
		var base = boca + dir * 16
		var target = fin if longitud < 2 else boca + dir * minf(63, (longitud - 1.21) * u)
		camino([base.x - n.x * 5, base.y - n.y * 5, base.x + dir.x * 6, base.y + dir.y * 6, base.x + n.x * 5, base.y + n.y * 5], Color(1, 0.8, 0.47, 0.95), 2.1)
		var c = BLANCO if g.confirmacion <= 0 else NARANJA
		for i in range(4):
			var q = Vector2.RIGHT.rotated(i * PI * 0.5 + (0.785 if g.confirmacion > 0 else 0.0))
			draw_line(target + q * 4, target + q * 10, c, 2.1, true)
		draw_circle(target, 1.8, c)
	if g.destello > 0 and g.arma != 6:
		for i in range(6):
			var n = dir.rotated(i * TAU / 6 + t * 13)
			draw_line(boca, boca + n * 12, Color(1, 0.66, 0.23, 0.8), 3.6, true)
		particula(FULGOR, boca, 36, Color(1, 0.69, 0.28, 0.8))
		draw_circle(boca, 8, Color(1, 0.89, 0.51, 0.96))
		draw_circle(boca, 4, Color.WHITE)
	if g.recarga > 0:
		aro(p, 38, Color(0.017, 0.041, 0.046, 0.74), 5)
		aro(p, 38, AMBAR, 4, - PI * 0.5, - PI * 0.5 + TAU * (1 - g.recarga / g.recarga_total))
