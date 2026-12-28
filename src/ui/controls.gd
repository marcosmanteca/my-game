extends RefCounted

var dedos = {}
var movimiento = Vector2.ZERO
var punteria = Vector2.ZERO
var fuego = false
var apuntando = false
var raton = Vector2.ZERO
var mouse_down = false
var mouse_activo = false
var pulgar_izq = Vector2.ZERO
var pulgar_der = Vector2.ZERO
var centro_i = Vector2.ZERO
var centro_d = Vector2.ZERO
var radio = 86.0
var objetivo = Vector2.ZERO
var bomba_inicio = Vector2.ZERO
var bomba_pos = Vector2.ZERO
var mult = 1.0
var zurdo = false
var botones = []
var enfocado = ""
var inset = Vector2.ZERO
var ultimo_toque = false

func soltar():
	dedos.clear()
	enfocado = ""
	pulgar_izq = centro_i
	pulgar_der = centro_d
	movimiento = Vector2.ZERO
	punteria = Vector2.ZERO
	fuego = false
	apuntando = false
	mouse_activo = false
	mouse_down = false

func geometria(tam: Vector2, ajustes: Dictionary, seguro: Vector2):
	inset = seguro
	mult = [0.86, 1.0, 1.14][ajustes.mandos]
	zurdo = ajustes.zurdo
	radio = 88 * mult
	var ix = maxf(148 * mult, 134) + seguro.x
	var iy = tam.y - maxf(138 * mult, 127) - seguro.y
	centro_i = Vector2(tam.x - ix if zurdo else ix, iy)
	centro_d = Vector2(ix if zurdo else tam.x - ix, iy)
	if !dedos.values().has("mover"): pulgar_izq = centro_i
	if !dedos.values().has("apuntar"): pulgar_der = centro_d

func pulsado(p: Vector2):
	for i in range(botones.size() - 1, -1, -1):
		var b = botones[i]
		if b.rect.has_point(p): return b.accion
	return ""

func tocado(i: int, p: Vector2, presiona: bool, m):
	ultimo_toque = i >= 0
	var g = m.g
	if presiona:
		var b = pulsado(p)
		if b != "":
			if b == "bomba" and apuntando: return
			dedos[i] = b
			enfocado = b
			if b == "bomba":
				apuntando = true
				bomba_inicio = p
				bomba_pos = p
				ajusta_bomba(g)
			elif m.panel == "juego":
				if b == "esquiva" and movimiento == Vector2.ZERO: movimiento = andar()
				m.accion(b)
			return
		if m.panel != "juego" or g == null: return
		if i < 0:
			mouse_activo = true
			raton = p
			mouse_down = true
			return
		if (p.x < m.ui.size.x * 0.5) != zurdo:
			if dedos.values().has("mover"): return
			dedos[i] = "mover"
			pulgar_izq = centro_i if p.distance_to(centro_i) < radio * 1.17 else p
		else:
			if dedos.values().has("apuntar"): return
			dedos[i] = "apuntar"
			pulgar_der = centro_d if p.distance_to(centro_d) < radio * 1.17 else p
			mouse_activo = false
		arrastrado(i, p, m)
	else:
		var b = dedos.get(i, "")
		dedos.erase(i)
		if i < 0: mouse_down = false
		if b == "mover":
			movimiento = Vector2.ZERO
			pulgar_izq = centro_i
		elif b == "apuntar":
			punteria = Vector2.ZERO
			fuego = false
			pulgar_der = centro_d
		elif b == "bomba" and m.panel == "juego" and apuntando:
			bomba_pos = p
			ajusta_bomba(g)
			g.lanzar(objetivo)
			apuntando = false
		elif b == "marcar" and b == pulsado(p) and m.panel == "mapa": m.ui.marcar(p)
		elif b != "" and b == pulsado(p) and m.panel != "juego": m.accion(b)
		if enfocado == b: enfocado = ""

func arrastrado(i: int, p: Vector2, m):
	var b = dedos.get(i, "")
	if b == "mover":
		var v = (p - pulgar_izq) / radio
		movimiento = (v / 0.76).limit_length() if v.length() > 0.12 else Vector2.ZERO
	elif b == "apuntar":
		var v = (p - pulgar_der) / radio
		punteria = v.limit_length() if v.length() > 0.14 else Vector2.ZERO
		fuego = v.length() > 0.29
	elif b == "bomba":
		bomba_pos = p
		ajusta_bomba(m.g)
	elif i < 0:
		raton = p
		mouse_activo = true
		ultimo_toque = false

func ajusta_bomba(g):
	var v = bomba_pos - bomba_inicio
	objetivo = g.pos + g.mira * 6.35
	if v.length() > 19: objetivo = g.pos + (v / 18).limit_length(10.0)
	elif g.ayuda:
		var mejor = 1.0
		for z in g.enemigos:
			var r = z.p - g.pos
			var coste = absf(g.mira.angle_to(r)) + 0.044 * absf(r.length() - 5.5)
			if coste < mejor and r.length() <= 10.0 and g.barrio.visible(g.pos, z.p):
				mejor = coste
				objetivo = z.p
	var dir = g.pos.direction_to(objetivo)
	objetivo = g.pos + dir * g.barrio.rayar(g.pos, dir, g.pos.distance_to(objetivo), 0.04)

func andar() -> Vector2:
	if dedos.values().has("mover"): return movimiento
	var v = Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	return v.normalized()

func procesar(g, escena, dt):
	var move = andar()
	var aim = punteria
	if mouse_activo and !dedos.values().has("apuntar"):
		aim = g.pos.direction_to(escena.desde_pantalla(raton))
	if apuntando: ajusta_bomba(g)
	g.siguiente(dt, move, aim, fuego or mouse_down)
