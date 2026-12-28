extends "res://src/ui/effects.gd"

func hud():
	efectos()
	salud()
	oleada()
	marcador_puntos()
	mando()
	arma_actual()
	avisos()

func salud():
	var x = iz + 24
	var y = arriba + 21
	recorte(Rect2(x, y, 246, 74), CRISTAL, Color(1, 1, 1, 0.2), 10)
	var c = MENTA if g.vida > 45 else (ROJO if g.vida <= 25 else AMBAR)
	icono("vida", Vector2(x + 23, y + 23), 22, c)
	texto(str(g.vida), x + 44, y + 22, 26, BLANCO, BLACK)
	var ancho = 136.0
	caja(x + 91, y + 18, ancho, 11, Color("3c4a4b"))
	caja(x + 91, y + 18, ancho * g.vida / g.max_vida, 11, c)
	for i in range(1, 5): linea(x + 91 + ancho * i / 5, y + 18, x + 91 + ancho * i / 5, y + 29, TINTA, 2)
	icono("escudo", Vector2(x + 23, y + 52), 22, MAR)
	texto(str(g.escudo), x + 44, y + 51, 24, BLANCO, BOLD)
	caja(x + 91, y + 49, ancho, 7, Color("3c4a4b"))
	caja(x + 91, y + 49, ancho * g.escudo / 100.0, 7, MAR)
	if g.combo >= 3 and g.en_combo > 0:
		recorte(Rect2(x, y + 83, 183, 43), CRISTAL)
		texto("%d KILL STREAK" % g.combo, x + 13, y + 103, 21, BLANCO, BOLD)
		texto("×" + str(g.multiplicador()).replace(".0", ""), x + 169, y + 103, 25, AMBAR, BLACK, 2)
		caja(x, y + 123, 183 * g.en_combo / 3, 3, NARANJA)
	if g.fase == "respiro": radar(Vector2(x + 67, y + 166))

func radar(p: Vector2):
	var a = 126.0
	caja(p.x - a * 0.5, p.y - a * 0.5, a, a, CRISTAL)
	var u = a / 84.0
	for r in g.barrio.solidos: draw_rect(Rect2(p + r.position * u, r.size * u), LINEA)
	for it in g.botines:
		var color = [AMBAR, MAR, MENTA, MENTA, MAR, NARANJA, MORADO, ROJO, AMBAR][it.tipo]
		draw_circle(p + it.p * u, 2 if it.tipo == 0 else 1.5, color)
	draw_circle(p + g.pos * u, 4, BLANCO)
	aro(p + g.pos * u, 7, BLANCO, 1.3)
	if g.baliza != null: aro(p + g.baliza.p * u, 5, MAR, 1.8)
	caja(p.x - a * 0.5, p.y + a * 0.5, a, 25, CRISTAL)
	texto("OPEN MAP", p.x, p.y + a * 0.5 + 11, 16, BLANCO, BOLD, 1)
	click("mapa", Rect2(p - Vector2.ONE * a * 0.5, Vector2(a, a + 25)))

func oleada():
	var x = w * 0.5
	var y = arriba + 18
	recorte(Rect2(x - 134, y, 268, 67), CRISTAL, Color(1, 1, 1, 0.17), 11)
	var tit = "WAVE %02d" % g.ronda
	var color = NARANJA
	var tiempo = C.reloj(g.tiempo)
	if g.fase == "respiro":
		tit = "INTERMISSION"
		tiempo = "00:%02d" % ceili(g.pausa)
		color = MENTA
	texto(tit, x - 117, y + 28, 28, BLANCO, BLACK)
	icono("tiempo", Vector2(x + 36, y + 30), 21, GRIS)
	texto(tiempo, x + 118, y + 28, 24, BLANCO, BOLD, 2)
	caja(x - 118, y + 54, 236, 4, LINEA)
	var pct = (g.pausa / C.DESCANSO if g.fase == "respiro" else clampf(g.reloj_ola / C.DURACION, 0.013, 1))
	caja(x - 118, y + 54, 236 * pct, 4, color)
	if g.jefe != null:
		var z = g.jefe
		recorte(Rect2(x - 189, y + 76, 378, 46), CRISTAL, Color.TRANSPARENT, 6)
		texto(C.ENEMIGOS[z.tipo][0].to_upper(), x, y + 91, 21, BLANCO, BOLD, 1)
		caja(x - 174, y + 108, 348, 6, LINEA)
		caja(x - 174, y + 108, 348 * clampf(float(z.hp) / z.max_hp, 0, 1), 6, ROJO)
	elif g.evento > 0 or g.salieron >= C.cupo(g.ronda) and g.fase == "accion":
		var titulo = C.EVENTOS[g.evento].to_upper() if g.evento != 0 else "%d LEFT" % g.enemigos.size()
		recorte(Rect2(x - 89, y + 76, 178, 35), CRISTAL)
		texto(titulo, x, y + 92, 20, AMBAR, BOLD, 1)

func marcador_puntos():
	var x = w - iz - 27
	var y = arriba + 21
	var r = Rect2(x - 64, y, 64, 64)
	recorte(r, Color(0.15, 0.23, 0.27, 0.87) if foco("pausa") else CRISTAL, Color(1, 1, 1, 0.21))
	click("pausa", r.grow(6))
	icono("pausa", r.get_center(), 30, BLANCO)
	recorte(Rect2(x - 271, y, 193, 74), CRISTAL, Color(1, 1, 1, 0.17))
	icono("trofeo", Vector2(x - 246, y + 23), 21, AMBAR)
	texto(C.miles(g.puntos), x - 94, y + 21, 28, BLANCO, BLACK, 2, 132)
	icono("bajas", Vector2(x - 246, y + 53), 20, GRIS)
	texto(str(g.bajas) + (" KILL" if g.bajas == 1 else " KILLS"), x - 94, y + 51, 21, GRIS, BOLD, 2, 135)

func boton_redondo(p: Vector2, r: float, ico: String, id: String, col: Color = BLANCO):
	var activo = ctrl.dedos.values().has(id)
	draw_circle(p, r, Color(0.23, 0.29, 0.28, 0.84) if activo else Color(0.018, 0.056, 0.075, 0.68))
	aro(p, r, Color(col, 0.78 if activo else 0.55), 1.8)
	icono(ico, p, r * 0.91, col)
	click(id, Rect2(p - Vector2.ONE * (r + 4), Vector2.ONE * (2 * r + 8)))

func stick(p: Vector2, v: Vector2, a: bool, ic: String, c: Color):
	var r = ctrl.radio
	var pulso = 0.95 if a else 0.66
	draw_circle(p, r, Color(0.018, 0.053, 0.069, 0.31 if a else 0.25))
	aro(p, r, Color(0.94, 0.97, 0.94, 0.33), 1.6)
	for i in range(4):
		var ang = i * PI * 0.5
		aro(p, r - 6, Color(c, pulso), 2.6, ang - 0.26, ang + 0.26)
		if !a and ic == "caminar":
			var q = p + Vector2.RIGHT.rotated(ang) * (r - 22)
			icono("flecha", q, 14, Color(c, 0.54), ang)
	var d = p + v.limit_length() * r * 0.79
	draw_circle(d, 35 * ctrl.mult, Color(0.066, 0.113, 0.139, 0.59))
	aro(d, 35 * ctrl.mult, Color(c, pulso), 1.7)
	icono(ic, d, 32 * ctrl.mult, Color(c, 0.82))

func mando():
	var k = ctrl.mult
	var sign_x = -1 if ctrl.zurdo else 1
	var centro = ctrl.centro_d
	stick(ctrl.pulgar_izq, ctrl.movimiento, ctrl.dedos.values().has("mover"), "caminar", BLANCO)
	stick(ctrl.pulgar_der, ctrl.punteria, ctrl.dedos.values().has("apuntar"), "mira", NARANJA)
	var esquiva = ctrl.centro_i + Vector2(133 * sign_x, -63) * k
	boton_redondo(esquiva, 38 * k, "esquiva", "esquiva", Color(BLANCO, 0.45) if g.esquiva > 0 else BLANCO)
	if g.esquiva > 0:
		aro(esquiva, 38 * k, NARANJA, 4, - PI * 0.5, - PI * 0.5 + TAU * (1 - g.esquiva / g.espera()))
		texto("%.1f" % g.esquiva, esquiva.x, esquiva.y + 16, 16, BLANCO, BOLD, 1)
	var cambio = centro + Vector2(-137 * sign_x, 26) * k
	var bomba = centro + Vector2(-121 * sign_x, -83) * k
	boton_redondo(cambio, 38 * k, "cambio", "cambio")
	boton_redondo(bomba, 40 * k, ["bomba", "fuego", "mina"][g.tipo_granada], "bomba", AMBAR if g.nadas[g.tipo_granada] > 0 else GRIS)
	var contador = bomba + Vector2(29 * sign_x, -25) * k
	draw_circle(contador, 14 * k, AMBAR)
	texto(str(g.nadas[g.tipo_granada]), contador.x, contador.y - 1, 19, FONDO, BLACK, 1)
	if g.nadas.count(0) < 2:
		var extra = bomba + Vector2(-71 * sign_x, -15) * k
		boton_redondo(extra, 24 * k, "flecha", "tipo")
	if g.objetivo_arma != null:
		var id = g.objetivo_arma.id
		var p = centro + Vector2(-82 * sign_x, -184) * k
		var r = Rect2(p.x - 112, p.y - 32, 224, 64)
		recorte(r, Color(0.105, 0.092, 0.057, 0.96), AMBAR, 9)
		click("recoge", r)
		icono("arma", p - Vector2(80, 0), 35, AMBAR)
		var s = "PICK UP" if -1 in g.armas else "SWAP FOR"
		if id in g.armas: s = "ADD AMMO"
		texto(s, p.x - 52, p.y - 14, 16, AMBAR, BOLD)
		texto(C.ARMAS[id][0].to_upper(), p.x - 52, p.y + 9, 23, BLANCO, BOLD, 0, 153)

func arma_actual():
	var p = Vector2(w * 0.5, h - arriba - 65)
	var r = Rect2(p.x - 165, p.y - 41, 330, 82)
	recorte(r, Color(0.025, 0.056, 0.075, 0.88), Color(1, 1, 1, 0.29))
	click("recarga", r)
	silueta_arma(g.arma, p + Vector2(-105, -7), 1.08)
	var a = C.ARMAS[g.arma]
	var arma = a[0].to_upper()
	var balas = str(g.cartuchos[g.arma])
	var reserva = "∞" if g.arma == 0 else str(g.municion[a[2]])
	var col = AMBAR if g.cartuchos[g.arma] <= a[1] * 0.23 else BLANCO
	texto(balas, p.x + 2, p.y - 9, 43, col, BLACK, 2)
	texto("/  " + reserva, p.x + 12, p.y - 5, 24, GRIS, BOLD)
	icono("recarga", p + Vector2(128, -5), 32, AMBAR if g.recarga > 0 else BLANCO)
	if g.recarga > 0:
		texto("RELOADING", p.x - 146, p.y + 21, 16, AMBAR, BOLD)
		caja(p.x - 36, p.y + 19, 168, 4, LINEA)
		caja(p.x - 36, p.y + 19, 168 * (1 - g.recarga / g.recarga_total), 4, NARANJA)
	else:
		texto(arma, p.x - 145, p.y + 20, 17, GRIS, BOLD)
		var cal = C.MUNICION[a[2]].to_upper()
		if g.especial != 0 and g.arma <= 5: cal = C.N_BOTIN[g.especial].to_upper() + "   " + str(g.carga_especial)
		texto(cal, p.x + 140, p.y + 20, 16, AMBAR if g.especial and g.arma <= 5 else GRIS, BOLD, 2, 140)
	for j in range(3):
		caja(p.x - 40 + 28 * j, p.y + 48, 22, 4, NARANJA if g.slot == j else (GRIS if g.armas[j] != -1 else LINEA))

func avisos():
	if g.duracion_cartel > 0:
		var alpha = minf(1.0, g.duracion_cartel * 3.0)
		var x = w * 0.5
		var y = arriba + (218 if g.jefe != null else 166)
		recorte(Rect2(x - 192, y - 45, 384, 94), Color(0.018, 0.044, 0.052, 0.77 * alpha), Color.TRANSPARENT, 12)
		caja(x - 47, y - 45, 94, 3, Color(NARANJA, alpha))
		texto(g.cartel, x, y - 10, 41, Color(BLANCO, alpha), BLACK, 1)
		texto(g.subtitulo, x, y + 24, 19, Color(AMBAR, alpha), BOLD, 1)
	if g.aviso_t > 0:
		var y = h - arriba - 145
		var txt = g.aviso
		var tw = minf(w - 736, BOLD.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 32)
		recorte(Rect2((w - tw) * 0.5, y - 18, tw, 36), Color(0.023, 0.055, 0.072, 0.85), Color.TRANSPARENT, 6)
		texto(g.aviso, w * 0.5, y - 1, 20, BLANCO, BOLD, 1, tw - 24)
