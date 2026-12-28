extends Control

const C = preload("res://src/game/catalog.gd")
const PERFIL = preload("res://src/game/profile.gd")
const NORMAL = preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const BOLD = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const BLACK = preload("res://assets/fonts/BarlowCondensed-Black.ttf")
const BLANCO = Color("f1efe4")
const NARANJA = Color("ff782e")
const AMBAR = Color("ffbf64")
const ROJO = Color("ff5548")
const MAR = Color("84d9dd")
const MENTA = Color("9ddc9e")
const MORADO = Color("d4a0f4")
const GRIS = Color("a3b6b9")
const FONDO = Color("0c191f")
const TINTA = Color("111b1f")
const LINEA = Color("425158")
const CRISTAL = Color(0.037, 0.081, 0.104, 0.85)
const ORO = Color("ffd491")
var m
var w = 1280.0
var h = 720.0
var t = 0.0
var iz = 0.0
var arriba = 0.0
var botones = []
var hover = ""
var g
var ctrl

func texto(s: String, x: float, y: float, tam: int = 24, col: Color = BLANCO, f: Font = NORMAL, align: int = 0, max_ancho: float = 0):
	var ancho = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	if max_ancho > 0 and ancho > max_ancho:
		tam = maxi(10, int(tam * max_ancho / ancho))
		ancho = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var px = x - ancho * 0.5 if align == 1 else (x - ancho if align == 2 else x)
	var baseline = y + (f.get_ascent(tam) - f.get_descent(tam)) * 0.5
	draw_string(f, Vector2(roundf(px), roundf(baseline)), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)

func caja(x: float, y: float, an: float, al: float, c: Color):
	draw_rect(Rect2(x, y, an, al), c)

func linea(x: float, y: float, xx: float, yy: float, c: Color, grosor: float = 1.0):
	draw_line(Vector2(x, y), Vector2(xx, yy), c, grosor, true)

func camino(pts: Array, c: Color, gr: float = 2.0):
	var arr = PackedVector2Array()
	for i in range(0, pts.size(), 2): arr.append(Vector2(pts[i], pts[i + 1]))
	draw_polyline(arr, c, gr, true)

func pol(pts: Array, c: Color):
	var arr = PackedVector2Array()
	for i in range(0, pts.size(), 2): arr.append(Vector2(pts[i], pts[i + 1]))
	draw_colored_polygon(arr, c)

func recorte(r: Rect2, c: Color, borde: Color = Color.TRANSPARENT, n: float = 10):
	var x = r.position.x
	var y = r.position.y
	var xx = r.end.x
	var yy = r.end.y
	var p = [x, y, xx - n, y, xx, y + n, xx, yy, x + n, yy, x, yy - n]
	pol(p, c)
	if borde.a > 0:
		p.append_array([x, y])
		camino(p, borde, 1.3)

func aro(p: Vector2, r: float, c: Color, k: float = 1.5, a: float = 0, b: float = TAU):
	if b - a > 0.001: draw_arc(p, r, a, b, 48, c, k, true)

func franjas(x: float, y: float, n: int, al: float, an: float, col: Color, gap: float = 4):
	for i in range(n):
		var a = x + i * (an + gap)
		pol([a + al * 0.36, y, a + al * 0.36 + an, y, a + an, y + al, a, y + al], col)

func click(id: String, r: Rect2):
	botones.append({"accion": id, "rect": r})

func foco(id: String) -> bool:
	return ctrl.enfocado == id or hover == id

func boton(r: Rect2, s: String, id: String, tipo: int = 0, ico: String = "", tam: int = 26):
	click(id, r)
	var on = foco(id)
	var fg = FONDO if tipo == 1 else BLANCO
	var fondo = NARANJA if tipo == 1 else (Color(0.47, 0.108, 0.088, 0.93) if tipo == 2 else Color(0.063, 0.118, 0.145, 0.94))
	var borde = NARANJA if tipo == 1 else (ROJO if tipo == 2 else Color("506167"))
	if on:
		fondo = fondo.lightened(0.11)
		borde = BLANCO
	recorte(r, fondo, borde, 10)
	var c = r.get_center()
	if ico != "" and s != "":
		var txt_size = minf(r.size.x - 49, BOLD.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
		icono(ico, c + Vector2( - txt_size * 0.5 - 13, 0), minf(tam, 29), fg)
		texto(s, c.x + 17, c.y - 1, tam, fg, BOLD, 1, r.size.x - 49)
	elif ico != "": icono(ico, c, 31, fg)
	else: texto(s, c.x, c.y - 1, tam, fg, BOLD, 1, r.size.x - 20)

func icono(id: String, p: Vector2, tam: float, c: Color, rot: float = 0.0):
	draw_set_transform(p, rot, Vector2.ONE * tam / 32.0)
	var o = Vector2.ZERO
	match id:
		"jugar": pol([-9, -13, 13, 0, -9, 13], c)
		"atras": camino([5, -11, -7, 0, 5, 11], c, 3.8)
		"flecha": camino([-6, -11, 6, 0, -6, 11], c, 3.7)
		"doble", "esquiva":
			for j in [-9, 1]: camino([j, -10, j + 8, 0, j, 10], c, 4.2)
		"pausa":
			caja(-10, -11, 7, 22, c)
			caja(3, -11, 7, 22, c)
		"guia":
			camino([-13, -11, -5, -11, 0, -8, 5, -11, 13, -11, 13, 10, 5, 10, 0, 13, -5, 10, -13, 10, -13, -11], c, 2.4)
			linea(0, -8, 0, 12, c, 2.4)
			for i in [-5, 0, 5]: linea(-10, i, -4, i, c, 1.5)
		"opciones":
			for j in range(8):
				var v = Vector2.RIGHT.rotated(j * PI / 4)
				draw_line(v * 9, v * 14, c, 4.9, true)
			aro(o, 9, c, 4.4)
			aro(o, 3, c, 1.8)
		"cifras":
			caja(-12, 1, 6, 11, c)
			caja(-3, -6, 6, 18, c)
			caja(6, -13, 6, 25, c)
		"trofeo":
			camino([-9, -12, 9, -12, 8, -2, 6, 2, 2, 5, -2, 5, -6, 2, -8, -2, -9, -12], c, 2.5)
			for j in [-1, 1]: camino([9 * j, -9, 14 * j, -9, 13 * j, -3, 10 * j, 0, 7 * j, 0], c, 2)
			linea(0, 5, 0, 11, c, 3)
			linea(-7, 12, 7, 12, c, 3)
		"escudo": camino([0, -13, 11, -9, 11, 0, 8, 7, 0, 13, -8, 7, -11, 0, -11, -9, 0, -13], c, 3.0)
		"vida":
			caja(-4, -13, 8, 26, c)
			caja(-13, -4, 26, 8, c)
		"tiempo":
			aro(o, 12, c, 2.6)
			camino([0, -8, 0, 0, 6, 4], c, 2.4)
		"bajas":
			pol([-12, 2, -12, -6, -8, -11, 0, -13, 8, -11, 12, -6, 12, 2, 7, 6, 7, 12, -7, 12, -7, 6], c)
			for i in [-1, 1]:
				pol([i * 2, -1, i * 9, -4, i * 8, 1, i * 3, 3], TINTA)
				linea(i * 2.6, 8, i * 2.6, 13, TINTA, 1.8)
			pol([0, 2, 2, 6, -2, 6], TINTA)
		"mira":
			aro(o, 9, c, 2.1)
			draw_circle(o, 2, c)
			for i in range(4):
				var v = Vector2.RIGHT.rotated(i * PI * 0.5)
				draw_line(v * 6, v * 15, c, 2.8, true)
		"cambio":
			camino([-13, -6, 11, -6, 5, -12], c, 3)
			camino([13, 6, -11, 6, -5, 12], c, 3)
		"recarga":
			aro(o, 10.8, c, 3.1, - 0.28, 4.32)
			pol([-8, -16, 3, -11, -8, -5], c)
		"bomba":
			camino([-8, -5, -4, -9, 5, -9, 10, -4, 10, 6, 5, 12, -4, 12, -9, 6, -9, -5], c, 2.3)
			camino([-4, -10, -4, -14, 8, -14, 14, -6], c, 2.2)
			for i in [-2, 4]: linea(-8, i, 9, i, c, 1.7)
			for i in [-3, 4]: linea(i, -9, i, 11, c, 1.7)
		"fuego":
			pol([-4, 13, -10, 8, -12, 1, -7, -6, -5, 1, 0, -5, 0, -15, 9, -6, 12, 2, 9, 10, 4, 13, 5, 6, 0, 1, -4, 7], c)
		"mina":
			camino([-13, 6, -9, 0, 9, 0, 13, 6, 12, 10, -12, 10, -13, 6], c, 2.6)
			for i in [-1, 1]: linea(i * 4, -5, i * 9, -12, c, 2.3)
			linea(0, -5, 0, -14, c, 2.3)
		"balas":
			for x in [-9, 0, 9]:
				pol([x - 3, 8, x - 3, -6, x, -12, x + 3, -6, x + 3, 8], c)
				caja(x - 3, 10, 6, 2, c)
		"caja":
			camino([-13, -10, 13, -10, 13, 10, -13, 10, -13, -10], c, 2.6)
			linea(-12, -4, 12, -4, c, 2.4)
			caja(-3, -6, 6, 6, c)
		"arma":
			pol([-15, -4, 9, -4, 9, -1, 15, -1, 15, 2, 5, 2, 1, 8, -3, 8, 0, 2, -5, 2, -9, 9, -13, 9, -10, 2, -15, 3], c)
			caja(-5, -8, 11, 3, c)
		"trueno": pol([1, -14, 11, -14, 3, -3, 12, -3, -5, 14, -1, 3, -12, 3], c)
		"estrella":
			for i in range(3): draw_line(Vector2.UP.rotated(i * PI / 3) * 14, Vector2.DOWN.rotated(i * PI / 3) * 14, c, 4, true)
		"aviso":
			camino([0, -13, 14, 11, -14, 11, 0, -13], c, 2.3)
			caja(-1.5, -5, 3, 7, c)
			caja(-1.5, 4, 3, 3, c)
		"caminar":
			draw_circle(Vector2(5, -11), 3.7, c)
			camino([-12, -1, -5, -7, 2, -6, 6, 0, 12, 0], c, 3.1)
			camino([2, -6, -3, 3, -8, 9, -15, 7], c, 3.6)
			camino([-3, 3, 5, 5, 3, 14], c, 3.5)
		"visto": camino([-12, -1, -4, 8, 12, -9], c, 3.6)
		"mas":
			linea(-10, 0, 10, 0, c, 3)
			linea(0, -10, 0, 10, c, 3)
		"equis":
			linea(-10, -10, 10, 10, c, 3)
			linea(-10, 10, 10, -10, c, 3)
		"mapa":
			camino([-13, -10, -4, -13, 4, -9, 13, -12, 13, 10, 4, 13, -4, 9, -13, 12, -13, -10], c, 2.4)
			linea(-4, -13, -4, 9, c, 1.7)
			linea(4, -9, 4, 13, c, 1.7)
		"sonido":
			pol([-12, -4, -6, -4, 1, -11, 1, 11, -6, 4, -12, 4], c)
			aro(Vector2(-1, 0), 9, c, 2.3, - 0.89, 0.89)
			aro(Vector2(-1, 0), 15, c, 2.3, - 0.86, 0.86)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)

func silueta_arma(id: int, p: Vector2, escala: float, c: Color = BLANCO):
	draw_set_transform(p, 0, Vector2.ONE * escala)
	if id == 0:
		pol([-22, -12, 23, -12, 23, -2, -4, -2, -11, 16, -23, 16, -18, -2, -22, -3], c)
		camino([-6, 6, 3, 6, 7, -4], c, 2.0)
	else:
		var l = [0, 24, 33, 30, 31, 41, 34, 32][id]
		var corto = id == 1
		pol([-41, -4, -22, -4, -17, -9, l - 10, -9, l - 10, 1, 1, 1, -5, 6, -12, 6, -15, 2, -23, 2, -35, 9, -42, 9], c)
		caja(l - 13, -6, 17, 4, c)
		caja(l + 3, -7, 5, 6, c)
		pol([-16, 0, -8, 0, -14, 14, -21, 14], c)
		if id != 2: caja(-9, -12, 15, 4, c)
		if id in [1, 3, 4]:
			pol([-3, 0, 6, 0, 10, 13, 3, 15], c)
		if id == 5:
			caja(-11, -17, 23, 5, c)
			caja(5, -19, 8, 8, c)
		if id == 2:
			caja(-1, 1, 24, 5, c)
			caja(5, 6, 13, 2, c)
		if id == 4: caja(-3, 0, 16, 14, c)
		if id == 6:
			caja(18, -11, 12, 13, c)
			draw_circle(Vector2(-5, 5), 10, c)
		if id == 7: draw_circle(Vector2(0, 4), 11, c)
		if corto: caja(-33, -1, 5, 5, c)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
