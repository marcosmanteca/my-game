extends "res://src/ui/hud.gd"
const PORTADA = preload("res://assets/ui/cover.png")
const TITLE = preload("res://assets/ui/title.png")
const VELO = preload("res://assets/ui/gradient.png")
const VINETA = preload("res://assets/ui/vignette.png")
var area_mapa = Rect2()

func _draw():
	w = size.x
	h = size.y
	t = m.t
	g = m.g
	ctrl = m.entrada
	iz = ctrl.inset.x
	arriba = ctrl.inset.y
	hover = "" if ctrl.ultimo_toque else ctrl.pulsado(get_local_mouse_position())
	botones = []
	if m.panel in ["inicio", "carga", "guia", "cifras", "opciones", "cerrar", "mapa"]:
		portada()
		if m.panel not in ["inicio", "carga"]: caja(0, 0, w, h, Color(0.02, 0.052, 0.069, 0.89))
	if m.panel in ["pausa", "mejora", "fin", "confirmar"]:
		caja(0, 0, w, h, Color(0.023, 0.055, 0.076, 0.82 if m.panel != "fin" else 0.91))
		draw_texture_rect(VINETA, Rect2(0, 0, w, h), false)
	match m.panel:
		"inicio": inicio()
		"carga": carga()
		"juego": hud()
		"pausa": menu_pausa()
		"fin": resultado()
		"mejora": escoger()
		"guia": guia()
		"cifras": cifras()
		"mapa": mapa_tactico()
		"opciones": opciones()
		"confirmar", "cerrar": confirmar()
	ctrl.botones = botones
	if m.error_guardado:
		texto("No se pudo guardar en el dispositivo", w * 0.5, h - 23, 19, ROJO, BOLD, 1)

func portada():
	var dim = PORTADA.get_size()
	var sc = maxf(w / dim.x, h / dim.y)
	var destino = dim * sc
	var dif = size - destino
	draw_texture_rect(PORTADA, Rect2(Vector2(dif.x * 0.72, dif.y * 0.13), destino), false)
	draw_texture_rect(VELO, Rect2(0, 0, w * 0.71, h), false, Color(1, 1, 1, 0.76))
	draw_texture_rect(VINETA, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, 0.49))
	for i in range(44):
		var r = i * 123.456
		var cycle = fmod(t * 0.16 + r, 1.0)
		var x = w * (0.4 + 0.49 * fmod(i * 0.7537, 1.0) + 0.07 * cycle) + sin(t + r) * 10
		var y = h * (0.98 - 0.59 * cycle + 0.14 * sin(i * 0.474))
		var c = Color(1, 0.38 + 0.39 * fmod(r, 1.0), 0.087, sin(cycle * PI) * 0.74)
		draw_line(Vector2(x, y), Vector2(x - 1, y + 2 + i % 4), c, 1.3 + (i % 3) * 0.52, true)

func inicio():
	var left = maxf(w * 0.064, iz + 32)
	var y = (h - 720) * 0.5
	var a = minf(1, (w * 0.4) / 435.0)
	var an = 435.0 * a
	var record = m.perfil.record
	var top = y + 81
	franjas(left, top, 3, 14, 7, NARANJA, 3)
	texto("SUPERVIVENCIA   /   ZONA DE CUARENTENA", left + 46, top + 6, 19, Color("d4ddd7"), BOLD, 0, an - 50)
	draw_texture_rect(TITLE, Rect2(left, y + 119, an, 248 * a), false)
	var by = y + 414
	var boton_jugar = Rect2(left, by, an, 76)
	click("jugar", boton_jugar)
	var naranja = NARANJA.lightened(0.16) if foco("jugar") else NARANJA
	recorte(boton_jugar, naranja, Color.TRANSPARENT, 14)
	caja(left + 3, by + 4, 2, 52, Color(1, 0.91, 0.72, 0.69))
	icono("jugar", Vector2(left + 39, by + 38), 29, TINTA)
	texto("JUGAR", left + 74, by + 36, 39, TINTA, BLACK)
	franjas(left + an - 91, by + 18, 5, 39, 7, Color(0.14, 0.094, 0.069, 0.41), 5)
	var gap = 10
	var bx = left
	for datos in [["cifras", "RÉCORDS", 0.35], ["guia", "GUÍA", 0.27], ["opciones", "AJUSTES", 0.38]]:
		var width = (an - gap * 2) * datos[2]
		boton(Rect2(bx, by + 92, width, 59), datos[1], datos[0], 0, datos[0], 21)
		bx += width + gap
	var rack = Rect2(w - iz - 226, arriba + 30, 192, 60)
	recorte(rack, Color(0.026, 0.06, 0.073, 0.87), Color(0.64, 0.73, 0.75, 0.34), 9)
	icono("trofeo", rack.position + Vector2(31, 30), 29, AMBAR)
	texto("MEJOR MARCA", rack.position.x + 59, rack.position.y + 15, 14, GRIS, BOLD)
	texto(C.miles(record.puntos) + " PTS", rack.position.x + 59, rack.position.y + 38, 26, BLANCO, BLACK, 0, 126)
	var pie = h - maxf(39, arriba + 20)
	linea(left, pie - 17, left + an, pie - 17, Color(0.77, 0.85, 0.85, 0.29))
	draw_circle(Vector2(left + 5, pie + 4), 4, MENTA)
	texto("SIN CONEXIÓN", left + 20, pie + 3, 16, Color("b1c2c2"), BOLD)
	texto("V. " + str(ProjectSettings.get_setting("application/config/version")), left + an, pie + 3, 16, GRIS, BOLD, 2)

func carga():
	caja(0, 0, w, h, Color(0.02, 0.04, 0.05, 0.47))
	var left = maxf(w * 0.064, iz + 30)
	texto("DESPLEGANDO", left, h * 0.68, 46, BLANCO, BLACK)
	texto("ZONA DE CUARENTENA", left, h * 0.68 + 42, 22, GRIS, BOLD)
	franjas(left, h * 0.68 + 83, 23, 9, 10, NARANJA)

func pagina_base(tit: String, s: String) -> Rect2:
	var an = minf(1124, w - 2 * (iz + 42))
	var x = (w - an) * 0.5
	var y = (h - 720) * 0.5 + maxf(0, arriba - 24)
	franjas(x, y + 47, 3, 15, 7, NARANJA, 3)
	texto(s, x + 49, y + 53, 19, GRIS, BOLD)
	texto(tit, x, y + 103, 60, BLANCO, BLACK)
	if m.panel != "fin": boton(Rect2(x + an - 149, y + 51, 149, 59), "VOLVER", "volver", 0, "atras", 23)
	linea(x, y + 148, x + an, y + 148, LINEA)
	return Rect2(x, y + 172, an, 464)

func menu_pausa():
	var x = w * 0.5
	var y = h * 0.5
	var a = 458.0
	recorte(Rect2(x - a * 0.5 - 44, y - 277, a + 88, 554), Color(0.038, 0.081, 0.099, 0.96), LINEA, 19)
	caja(x - 39, y - 277, 78, 4, NARANJA)
	texto("OLEADA %02d    /    %s" % [g.ronda, C.reloj(g.tiempo)], x, y - 222, 23, AMBAR, BOLD, 1)
	texto("EN PAUSA", x, y - 156, 76, BLANCO, BLACK, 1)
	boton(Rect2(x - a * 0.5, y - 82, a, 71), "CONTINUAR", "reanudar", 1, "jugar", 29)
	var ancho = (a - 20) / 3.0
	for i in range(3):
		var id = ["mapa", "guia", "opciones"][i]
		boton(Rect2(x - a * 0.5 + (ancho + 10) * i, y + 5, ancho, 64), ["MAPA", "GUÍA", "AJUSTES"][i], id, 0, id, 21)
	boton(Rect2(x - a * 0.5, y + 84, a, 63), "TERMINAR PARTIDA", "confirmar", 0, "equis", 23)
	texto("%s PTS      /      %d BAJAS" % [C.miles(g.puntos), g.bajas], x, y + 207, 25, GRIS, BOLD, 1)

func confirmar():
	var x = w * 0.5
	var y = h * 0.5
	var salir = m.panel == "cerrar"
	recorte(Rect2(x - 328, y - 157, 656, 314), FONDO, LINEA, 16)
	texto("¿CERRAR EL JUEGO?" if salir else "¿TERMINAR LA PARTIDA?", x, y - 88, 43, BLANCO, BLACK, 1)
	texto("Tus récords se guardan en este dispositivo." if salir else "Se guardará tu marca y perderás las mejoras de esta partida.", x, y - 17, 24, GRIS, NORMAL, 1, 600)
	boton(Rect2(x - 278, y + 45, 265, 68), "CANCELAR", "volver", 0, "", 25)
	boton(Rect2(x + 13, y + 45, 265, 68), "SALIR" if salir else "TERMINAR", "cerrar" if salir else "retirarse", 2, "", 25)

func opciones():
	var r = pagina_base("AJUSTES", "DISTRITO CERO   /   CONFIGURACIÓN")
	var ops = [
		["calidad", "Calidad gráfica", ["Baja", "Media", "Alta"]],
		["volumen", "Sonido", ["Silencio", "25 %", "50 %", "75 %", "100 %"]],
		["asistencia", "Ayuda al apuntar", []], ["vibracion", "Vibración", []],
		["zurdo", "Modo zurdo", []], ["temblor", "Sacudida de cámara", []],
		["mandos", "Tamaño de controles", ["Pequeño", "Mediano", "Grande"]],
		["numeros", "Cifras de daño", []], ["sangre", "Efectos de sangre", []]]
	var an = (r.size.x - 22) * 0.5
	for i in range(ops.size()):
		var opt = ops[i]
		var clave = "aj_" + opt[0]
		var x = r.position.x + (i % 2) * (an + 22)
		var y = r.position.y + (i / 2) * 87
		var caja_op = Rect2(x, y, an, 71)
		recorte(caja_op, Color("1c323a") if foco(clave) else CRISTAL, LINEA, 8)
		click(clave, caja_op)
		var v = m.perfil.ajustes[opt[0]]
		texto(opt[1], x + 21, y + 34, 26, BLANCO, BOLD, 0, an - 184)
		if opt[2].is_empty():
			var base = Vector2(x + an - 59, y + 35)
			draw_line(base - Vector2(16, 0), base + Vector2(16, 0), NARANJA if v else LINEA, 23)
			for k in [-1, 1]: draw_circle(base + Vector2(k * 16, 0), 11.5, NARANJA if v else LINEA)
			draw_circle(base + Vector2(16 if v else -16, 0), 8.7, FONDO if v else GRIS)
		else:
			texto(opt[2][v].to_upper(), x + an - 55, y + 34, 23, AMBAR, BOLD, 2, 116)
			icono("flecha", Vector2(x + an - 29, y + 36), 18, GRIS)
	texto("Los ajustes se guardan en este dispositivo.", r.position.x, r.end.y + 8, 20, GRIS, NORMAL, 0, r.size.x * 0.47)
	texto("Godot 4.7.2   •   godotengine.org/license   •   Barlow Condensed", r.end.x, r.end.y + 8, 17, GRIS, NORMAL, 2, r.size.x * 0.51)

func cifras():
	var r = pagina_base("RÉCORDS", "DISTRITO CERO   /   HISTORIAL LOCAL")
	var reg = m.perfil.record
	var datos = [["MEJOR MARCA", C.miles(reg.puntos), "trofeo"], ["OLEADA", str(reg.oleada), "mira"],
		["SUPERVIVENCIA", C.reloj(reg.tiempo), "tiempo"], ["MÁS BAJAS", str(reg.bajas), "bajas"]]
	var gap = 14
	var ancho = (r.size.x - 3 * gap) / 4.0
	for i in range(4):
		var x = r.position.x + (ancho + gap) * i
		var y = r.position.y
		recorte(Rect2(x, y, ancho, 132), CRISTAL, LINEA)
		caja(x, y, 50, 3, NARANJA if i == 0 else GRIS)
		icono(datos[i][2], Vector2(x + 30, y + 36), 26, AMBAR)
		texto(datos[i][0], x + 55, y + 34, 20, GRIS, BOLD)
		texto(datos[i][1], x + 20, y + 85, 53, BLANCO, BLACK, 0, ancho - 31)
	var a = r.position.x
	var b = r.position.y + 180
	texto("TRAYECTORIA", a, b, 29, BLANCO, BLACK)
	texto("BAJAS POR INFECTADO", a + r.size.x * 0.47, b, 29, BLANCO, BLACK)
	var filas = [["Partidas jugadas", str(reg.partidas)], ["Bajas acumuladas", str(reg.total)], ["Arma más usada", PERFIL.favorita(reg.tiros)], ["Jefes eliminados", str(reg.tipos[8] + reg.tipos[9] + reg.tipos[10])]]
	for i in range(4):
		var y = b + 54 + i * 53
		texto(filas[i][0], a, y, 24, GRIS)
		texto(filas[i][1], a + r.size.x * 0.41, y, 25, BLANCO, BOLD, 2, r.size.x * 0.2)
		linea(a, y + 27, a + r.size.x * 0.41, y + 27, LINEA)
	tabla_zombis(a + r.size.x * 0.47, b + 50, r.size.x * 0.53, reg.tipos, 37.5)

func tabla_zombis(x: float, y: float, an: float, datos: Array, alto: float):
	for i in range(datos.size()):
		var px = x + (i / 6) * (an * 0.52)
		var py = y + (i % 6) * alto
		caja(px, py - 6, 5, 14, Color(C.ENEMIGOS[i][7]))
		texto(C.ENEMIGOS[i][0], px + 15, py, 22, GRIS, NORMAL, 0, an * 0.44 - 45)
		texto(C.miles(datos[i]), px + an * 0.47, py, 23, BLANCO, BOLD, 2, 78)

func resultado():
	var r = pagina_base("FIN DE PARTIDA", "ZONA DE CUARENTENA   /   INFORME")

	var x = r.position.x
	var y = r.position.y
	texto("NUEVO RÉCORD" if m.nuevo else "PUNTUACIÓN", x, y + 16, 23, AMBAR, BOLD)
	texto(C.miles(g.puntos), x, y + 83, 91, BLANCO, BLACK, 0, r.size.x * 0.37)
	var a = r.size.x * 0.4
	for i in range(3):
		var xx = x + i * a / 3
		var valor = [str(g.ronda), C.reloj(g.tiempo), str(g.bajas)][i]
		texto(["OLEADA", "TIEMPO", "BAJAS"][i], xx, y + 168, 19, GRIS, BOLD)
		texto(valor, xx, y + 205, 35, BLANCO, BLACK)
	linea(x, y + 249, x + a - 14, y + 249, LINEA)
	texto("Arma más usada", x, y + 284, 23, GRIS)
	texto(PERFIL.favorita(g.tiros), x + a - 14, y + 284, 24, BLANCO, BOLD, 2, a * 0.51)
	texto("Último impacto", x, y + 323, 23, GRIS)
	texto(g.ultimo_dano, x + a - 14, y + 323, 24, ROJO, BOLD, 2, a * 0.5)
	var sx = x + r.size.x * 0.46
	texto("BAJAS POR INFECTADO", sx, y + 17, 28, BLANCO, BLACK)
	tabla_zombis(sx, y + 76, r.size.x * 0.54, g.por_tipo, 48)
	boton(Rect2(x, y + 390, a - 13, 74), "VOLVER A JUGAR", "jugar", 1, "jugar", 28)
	boton(Rect2(sx, y + 390, r.size.x * 0.54, 74), "MENÚ PRINCIPAL", "inicio", 0, "atras", 25)

func escoger():
	var y = (h - 720) * 0.5
	texto("OLEADA %02d SUPERADA   /   +%d PTS" % [g.ronda, g.ronda * 100], w * 0.5, y + 77, 24, AMBAR, BOLD, 1)
	texto("ELIGE UNA MEJORA", w * 0.5, y + 142, 65, BLANCO, BLACK, 1)
	var an = minf(338, (w - 2 * iz - 130) / 3.0)
	for i in range(3):
		var x = w * 0.5 + (i - 1) * (an + 24) - an * 0.5
		var j = g.opciones[i]
		var nombre = C.MEJORAS[j][0]
		var q = Rect2(x, y + 222, an, 348)
		var id = "ventaja" + str(i)
		var c = q.get_center()
		click(id, q)
		recorte(q, Color("172e37") if foco(id) else Color("101f27"), NARANJA if foco(id) else LINEA, 20)
		caja(x, y + 222, 54, 4, NARANJA)
		texto("0" + str(i + 1), x + 23, y + 251, 20, GRIS, BOLD)
		var simbolo = ["recarga", "balas", "caminar", "vida", "bomba", "trueno", "caja"][j]
		var p = Vector2(c.x, y + 304)
		draw_circle(p, 48, Color(0.94, 0.41, 0.13, 0.097))
		aro(p, 48, Color(0.94, 0.41, 0.13, 0.63), 1.6)
		icono(simbolo, p, 47, NARANJA)
		texto(nombre.to_upper(), c.x, y + 386, 32, BLANCO, BLACK, 1, an - 27)
		var s = C.MEJORAS[j][1]
		var sp = s.rfind(" ", int(s.length() * 0.57)) if s.length() > 28 else -1
		if sp > 0:
			texto(s.left(sp), c.x, y + 426, 22, GRIS, NORMAL, 1, an - 20)
			texto(s.substr(sp + 1), c.x, y + 451, 22, GRIS, NORMAL, 1, an - 20)
		else: texto(s, c.x, y + 433, 22, GRIS, NORMAL, 1, an - 20)
		recorte(Rect2(x + 22, y + 489, an - 44, 54), NARANJA)
		texto("ELEGIR", c.x, y + 515, 24, TINTA, BLACK, 1)
	texto("La partida está en pausa. La mejora dura hasta que mueras.", w * 0.5, y + 638, 23, GRIS, NORMAL, 1)

func guia():
	var r = pagina_base("GUÍA DE CAMPO", "DISTRITO CERO   /   SUPERVIVENCIA")
	var a = r.size.x
	var x = r.position.x
	var y = r.position.y
	var tab = (a - 30) / 4.0
	for i in range(4):
		boton(Rect2(x + i * (tab + 10), y, tab, 55), ["CONTROLES", "ARSENAL", "INFECTADOS", "SUPERVIVENCIA"][i], "pag" + str(i), 1 if m.pagina == i else 0, "", 23)
	y += 87
	match m.pagina:
		0:
			var teclado = OS.get_name() != "Android"
			var reglas = [
				["caminar", "Movimiento", "Arrastra el mando derecho." if ctrl.zurdo else "Arrastra el mando izquierdo.", "WASD o flechas"],
				["mira", "Apuntar y disparar", "Arrastra el izquierdo. Suelta para parar." if ctrl.zurdo else "Arrastra el derecho. Suelta para parar.", "Ratón y clic izquierdo"],
				["esquiva", "Deslizamiento", "Esquiva en la dirección del movimiento.", "Espacio"],
				["arma", "Recoger arma", "Acércate y pulsa el nombre del arma.", "E"],
				["cambio", "Cambiar arma", "Pulsa las dos flechas para alternar.", "Q / 1, 2, 3"],
				["recarga", "Recargar", "Toca el cargador o deja que se vacíe.", "R"],
				["bomba", "Lanzar explosivo", "Toca para lanzar o arrastra y suelta.", "G o clic derecho"],
				["flecha", "Cambiar explosivo", "Usa la flecha junto a la granada.", "F"]]
			for i in range(8):
				var z = reglas[i]
				var xx = x + (i % 2) * (a * 0.5 + 14)
				var yy = y + (i / 2) * 94
				icono(z[0], Vector2(xx + 27, yy + 29), 33, NARANJA)
				texto(z[1], xx + 63, yy + 11, 25, BLANCO, BOLD)
				texto(z[2], xx + 63, yy + 42, 21, GRIS, NORMAL, 0, a * 0.5 - 89)
				if teclado: texto(z[3], xx + a * 0.5 - 32, yy + 12, 18, AMBAR, NORMAL, 2)
				linea(xx, yy + 74, xx + a * 0.5 - 26, yy + 74, LINEA)
		1:
			var usos = ["Respaldo con munición ilimitada", "Fuego rápido a corta distancia", "Dispersión de nueve perdigones", "Precisión y potencia equilibradas", "Cargador de gran capacidad", "Atraviesa hasta tres objetivos", "Incendia a varios enemigos", "Daño en área. Mantén distancia"]
			for i in range(8):
				var xx = x + (i % 2) * (a * 0.5 + 14)
				var yy = y + (i / 2) * 97
				var arma = C.ARMAS[i]
				silueta_arma(i, Vector2(xx + 49, yy + 33), 0.92, AMBAR)
				texto(arma[0], xx + 112, yy + 10, 25, BLANCO, BOLD)
				texto("%d  /  %s" % [arma[1], C.MUNICION[arma[2]]], xx + a * 0.5 - 29, yy + 11, 20, MAR, NORMAL, 2)
				texto(usos[i], xx + 112, yy + 44, 21, GRIS, NORMAL, 0, a * 0.5 - 143)
				linea(xx, yy + 73, xx + a * 0.5 - 27, yy + 73, LINEA)
		2:
			for i in range(C.ENEMIGOS.size()):
				var z = C.ENEMIGOS[i]
				var xx = x + (i / 6) * (a * 0.5 + 13)
				var yy = y + (i % 6) * 66
				icono("bajas", Vector2(xx + 18, yy + 18), 26, Color(z[7]))
				texto(z[0].to_upper(), xx + 47, yy + 4, 22, BLANCO, BOLD)
				texto("%d PTS" % z[4], xx + a * 0.5 - 29, yy + 4, 18, AMBAR, BOLD, 2)
				texto(C.RASGOS[i], xx + 47, yy + 30, 20, GRIS, NORMAL, 0, a * 0.5 - 76)
		3:
			var premisas = [
				["tiempo", "Aguanta", "Cada segundo en combate vale 10 puntos. Al morir acaba la partida."],
				["mira", "Encadena bajas", "Cinco bajas seguidas multiplican por 1,5 y diez duplican. Tienes 3 s entre bajas."],
				["trofeo", "Supera oleadas", "Acaba con todos. Sumas 100 puntos por el número de la oleada y descansas 8 s."],
				["bajas", "Jefes y avisos", "Cada cinco oleadas aparece un jefe. Evita los círculos de peligro y las embestidas."],
				["estrella", "Elige mejoras", "En las oleadas 3 y 5 de cada bloque de cinco consigues una ventaja temporal."],
				["caja", "Explora", "Recoge recursos al pasar. Abre el mapa en pausa y toca el botín para marcarlo."]]
			for i in range(premisas.size()):
				var z = premisas[i]
				var yy = y + 20 + i * 64
				icono(z[0], Vector2(x + 20, yy), 30, NARANJA)
				texto(z[1], x + 58, yy, 24, BLANCO, BOLD)
				texto(z[2], x + 272, yy, 22, GRIS, NORMAL, 0, a - 290)
				linea(x, yy + 33, x + a, yy + 33, LINEA)


func marcar(p: Vector2):
	if g == null or !area_mapa.has_point(p): return
	var escala = area_mapa.size.x / 84.0
	var posicion = (p - area_mapa.get_center()) / escala
	var mas_cerca = 21.5 / escala
	var elegido = null
	for it in g.botines:
		var dist = posicion.distance_to(it.p)
		if dist < mas_cerca:
			mas_cerca = dist
			elegido = it
	if elegido != null:
		g.baliza = elegido
	else:
		g.baliza = {"uid": -1, "p": g.barrio.cerca_libre(posicion, 0.4)}
	m.sfx.tocar("clic", -10, 1.35)
	queue_redraw()

func mapa_tactico():
	var r = pagina_base("MAPA TÁCTICO", "DISTRITO CERO   /   OLEADA %02d   /   EN PAUSA" % g.ronda)
	var lado = minf(r.size.y, r.size.x * 0.44)
	area_mapa = Rect2(r.position, Vector2.ONE * lado)
	click("marcar", area_mapa)
	var centro = area_mapa.get_center()
	var escala = lado / 84.0
	draw_rect(area_mapa, Color("0c1a21"))
	for i in range(-4, 5):
		for dir in [Vector2.RIGHT, Vector2.DOWN]:
			var p = centro + dir * i * 10 * escala
			var u = dir.orthogonal() * lado * 0.5
			draw_line(p - u, p + u, Color("1c3038"), 1.0)
	for obj in g.barrio.solidos:
		draw_rect(Rect2(centro + obj.position * escala, obj.size * escala), Color("42535a"))
	draw_rect(area_mapa.grow(-2.0 * escala), LINEA, false, 2.0)
	draw_rect(area_mapa, LINEA, false, 1.5)
	var colores = [AMBAR, MAR, MENTA, MENTA, MENTA, NARANJA, MAR, MAR, AMBAR]
	for z in g.enemigos:
		var p = centro + z.p * escala
		if z.tipo >= 8: icono("bajas", p, 21, ROJO)
		else: draw_circle(p, 3.8, ROJO)
	for it in g.botines:
		var p = centro + it.p * escala
		var c = colores[it.tipo]
		if it.tipo in [0, 8]:
			draw_circle(p, 10, FONDO)
			aro(p, 10, c, 1.2)
			icono("arma" if it.tipo == 0 else "caja", p, 14, c)
		elif it.tipo in [2, 3, 4]:
			icono("escudo" if it.tipo == 4 else "vida", p, 12, c)
		elif it.tipo == 5:
			draw_circle(p, 6, c)
			draw_circle(p, 2, TINTA)
		else:
			caja(p.x - 3, p.y - 3, 7, 7, c)
	var yo = centro + g.pos * escala
	var v = g.mira
	var u = v.orthogonal()
	aro(yo, 12, Color(BLANCO, 0.45), 1.5)
	draw_colored_polygon(PackedVector2Array([yo + v * 11, yo - v * 8 + u * 7, yo - v * 4, yo - v * 8 - u * 7]), BLANCO)
	var x = r.position.x + lado + 36
	var y = r.position.y
	var ancho = r.end.x - x
	if g.baliza != null:
		var p = centro + g.baliza.p * escala
		draw_dashed_line(yo, p, Color(MAR, 0.94), 1.7, 6)
		aro(p, 17 + sin(t * 5), MAR, 2.5)
		var nombre = C.botin_nombre(g.baliza) if g.baliza.uid > 0 else "Punto de destino"
		texto(nombre.to_upper(), x, y + 10, 26, MAR, BLACK, 0, ancho - 112)
		texto("%d M" % roundi(g.pos.distance_to(g.baliza.p)), r.end.x, y + 10, 24, MAR, BOLD, 2)
	else:
		texto("TOCA EL MAPA PARA MARCAR UN DESTINO", x, y + 10, 23, BLANCO, BOLD, 0, ancho)
	var leyenda = [["arma", "Arma", AMBAR], ["balas", "Munición", MAR], ["vida", "Salud", MENTA], ["bomba", "Explosivo", NARANJA], ["bajas", "Enemigo", ROJO]]
	for j in range(leyenda.size()):
		var it = leyenda[j]
		var a = x + j * ancho * 0.2
		icono(it[0], Vector2(a + 9, y + 52), 18, it[2])
		texto(it[1], a + 25, y + 51, 19, GRIS, BOLD, 0, ancho * 0.2 - 30)
	linea(x, y + 79, r.end.x, y + 79, LINEA)
	texto("EQUIPO", x, y + 104, 26, BLANCO, BLACK)
	texto("CARGADOR    /    RESERVA", r.end.x, y + 105, 17, GRIS, BOLD, 2)
	for j in range(3):
		var id = g.armas[j]
		var py = y + 149 + 46 * j
		var col = AMBAR if j == g.slot else BLANCO
		if id >= 0:
			silueta_arma(id, Vector2(x + 32, py), 0.78, col)
			texto(C.ARMAS[id][0], x + 79, py, 22, col, BOLD, 0, ancho * 0.34)
			var calibre = C.ARMAS[id][2]
			var reserva = str(g.municion[calibre]) if id != 0 else "∞"
			texto(C.MUNICION[calibre] if id != 0 else "Pistola de apoyo", x + ancho * 0.54, py, 19, GRIS, NORMAL, 0, ancho * 0.25)
			texto(str(g.cartuchos[id]) + "   /   " + reserva, r.end.x, py, 23, col, BOLD, 2, ancho * 0.2)
		else:
			texto("Ranura disponible", x + 79, py, 21, GRIS)
		linea(x, py + 23, r.end.x, py + 23, LINEA)
	for j in range(3):
		var a = x + j * ancho / 3.0
		var col = AMBAR if j == g.tipo_granada else GRIS
		icono(["bomba", "fuego", "mina"][j], Vector2(a + 12, y + 296), 23, col)
		texto(C.ARROJABLE[j] + "  × " + str(g.nadas[j]), a + 33, y + 295, 22, col, BOLD)
	texto("MEJORAS", x, y + 351, 21, BLANCO, BOLD)
	if g.mejoras.max() == 0:
		texto("La primera se consigue tras la oleada 3.", x + 103, y + 351, 20, GRIS, NORMAL, 0, ancho - 104)
	else:
		for j in range(7):
			var a = x + 110 + j * (ancho - 105) / 7.0
			var col = AMBAR if g.mejoras[j] > 0 else LINEA
			icono(["recarga", "balas", "caminar", "vida", "bomba", "trueno", "caja"][j], Vector2(a + 8, y + 351), 20, col)
			texto(str(g.mejoras[j]), a + 25, y + 351, 20, col, BOLD)
	if g.baliza != null:
		boton(Rect2(x, y + 401, ancho * 0.45 - 8, 63), "QUITAR MARCA", "borrar_senal", 0, "equis", 22)
		boton(Rect2(x + ancho * 0.45 + 8, y + 401, ancho * 0.55 - 8, 63), "CONTINUAR", "reanudar", 1, "jugar", 25)
	else:
		boton(Rect2(x, y + 401, ancho, 63), "CONTINUAR", "reanudar", 1, "jugar", 25)
