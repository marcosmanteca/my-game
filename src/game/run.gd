extends RefCounted

const C = preload("res://src/game/catalog.gd")
const H = preload("res://src/game/horde.gd")
const B = preload("res://src/game/ballistics.gd")
const Calles = preload("res://src/game/streets.gd")
signal sonido(nombre: String, volumen: float, tono: float)
signal vibrar(ms: int)

var barrio
var rng = RandomNumberGenerator.new()
var fase = "accion"
var ronda = 1
var evento = 0
var tiempo = 0.0
var reloj_ola = 0.0
var pausa = 0.0
var salieron = 0
var sin_bajas = 0.0
var sin_refuerzos = 0.0
var ultimo_id = 0
var jefe = null
var apoyos = 0
var puntos = 0
var bajas = 0
var por_tipo = C.vacio(C.ENEMIGOS.size())
var por_arma = C.vacio(C.ARMAS.size())
var tiros = C.vacio(C.ARMAS.size())
var combo = 0
var en_combo = 0.0
var opciones = []
var mejoras = C.vacio(C.MEJORAS.size())
var especial = 0
var carga_especial = 0
var refuerzo_entregado = false
var cartel = ""
var subtitulo = ""
var duracion_cartel = 0.0
var aviso = ""
var aviso_t = 0.0
var ultimo_dano = ""
var centro = Vector2.ZERO
var ancho = 28.09
var alto = C.ALTO

var pos = Vector2.ZERO
var mira = Vector2(0.55, -0.835).normalized()
var velocidad = Vector2.ZERO
var curso = Vector2.UP
var corriendo = 0.0
var paso = 0.0
var slide = 0.0
var esquiva = 0.0
var inmu = 0.0
var impactos = 0.0
var temblor = 0.0
var vida = 100
var max_vida = 100
var escudo = 0
var ayuda = true
var armas = [1, -1, 0]
var slot = 0
var recarga = 0.0
var recarga_total = 0.0
var municion = [0, 120, 0, 0, 0, 0, 0]
var cartuchos = [12, 30, 0, 0, 0, 0, 0, 0]
var cadencia = 0.0
var culata = 0.0
var destello = 0.0
var confirmacion = 0.0
var nadas = [2, 0, 0]
var tipo_granada = 0
var retardo_bomba = 0.0
var paso_sonido = 0.0
var sonido_llama = 0.0
var objetivo_arma = null
var baliza = null
var cerca = null
var temporizador_objetos = 0.0
var botines = []
var enemigos = []
var barriles = []
var zonas = []
var proyectiles = []
var minas = []
var fx = []
var cadaveres = []
var arma: int:
	get: return armas[slot]

func _init(seed_in: int = 0, mapa = null):
	barrio = mapa if mapa != null else Calles.new()
	if seed_in == 0: rng.randomize()
	else: rng.seed = seed_in
	for par in [[-6.2, -2.5], [7.9, 2.4], [-8.75, 7.9], [13.2, 0.7], [-2.2, -9.6], [-9, 15], [-21.5, 9.3], [-15, 5.5], [16, -9], [16, 23], [-22, -17], [-32, 6], [24, -9], [-11, -26], [2, 24], [-14, -3], [-5, 32], [32, -12], [26, 19], [15, 11]]:
		barriles.append({"p": barrio.cerca_libre(Vector2(par[0], par[1]), 0.48), "hp": 18})

	soltar(Vector2(-3.65, -2.1), 0, 2)
	soltar(Vector2(4, 2.4), 1, 0)
	soltar(Vector2(0.4, -5.7), 5, 1)
	soltar(Vector2(-3.1, 5.8), 3, 0)
	var arsenal = [3, 4, 5, 6, 7]
	for lugar in [Vector2(-13, -9), Vector2(-22, -9), Vector2(16, 8), Vector2(-7, 21), Vector2(21, -22)]:
		soltar(lugar + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), 0, arsenal.pop_at(rng.randi_range(0, arsenal.size() - 1)))
	soltar(Vector2(9, -10), 2, 0)
	soltar(Vector2(13, -22.4), 4, 0)
	soltar(Vector2(-19, 10), 5, 2)
	soltar(Vector2(-14, 10), 5, 0)
	soltar(Vector2(12, 21), 1, 0)
	soltar(Vector2(-14, -4), 6, 0)
	for i in range(36): reponer()
	empezar_ola(1)

func empezar_ola(n: int):
	fase = "accion"
	ronda = n
	reloj_ola = 0
	salieron = 0
	sin_bajas = 0
	sin_refuerzos = 0
	apoyos = 0
	refuerzo_entregado = false
	evento = 1 + int((n - 6) / 3) % 3 if n >= 6 and n % 3 == 0 and n % 5 != 0 else 0
	jefe = null
	if n % 5 == 0:
		jefe = H.crear(self, 8 + (int(n / 5) - 1) % 3)
		titulo("OLEADA %02d" % n, C.ENEMIGOS[jefe.tipo][0].to_upper(), 2.5)
		suena("rugido", -6, 0.84)
	else:
		var rotulo = "ZONA DE CUARENTENA" if n == 1 else ("%d INFECTADOS" % C.cupo(n))
		if evento > 0: rotulo = C.EVENTOS[evento].to_upper()
		titulo("OLEADA %02d" % n, rotulo, 2.0)
		if n > 1: suena("grunido", -9, 0.81)
	if n > 1:
		for i in range(5): reponer()
		if botines.size() < 75: soltar(pos + Vector2.RIGHT.rotated(rng.randf_range(0, TAU)) * 4, 1, 0)

func titulo(a: String, b: String, d: float):
	cartel = a
	subtitulo = b
	duracion_cartel = d

func informar(s: String, t: float = 1.5):
	aviso = s
	aviso_t = t

func suena(s: String, db: float = 0.0, tono: float = 1.0):
	sonido.emit(s, db, tono)

func efecto(t: String, p: Vector2, q: Vector2, d: float, v: float = 0, id: int = -1):
	if fx.size() >= 164: fx.pop_front()
	fx.append({"tipo": t, "p": p, "q": q, "t": d, "d": d, "v": v, "id": id})

func renovar_fx(dt: float):
	for i in range(fx.size() - 1, -1, -1):
		fx[i].t -= dt
		if fx[i].t <= 0: fx.remove_at(i)
	for i in range(cadaveres.size() - 1, -1, -1):
		cadaveres[i].t -= dt
		if cadaveres[i].t <= 0: cadaveres.remove_at(i)

func siguiente(dt: float, move: Vector2, aim: Vector2, fire: bool):
	if fase != "accion" and fase != "respiro": return
	renovar_fx(dt)
	aviso_t = maxf(0, aviso_t - dt)
	duracion_cartel = maxf(0, duracion_cartel - dt)
	impactos = maxf(0, impactos - dt * 1.93)
	temblor = maxf(0, temblor - dt * 0.68)
	confirmacion = maxf(0, confirmacion - dt)
	inmu = maxf(0, inmu - dt)
	retardo_bomba = maxf(0, retardo_bomba - dt)
	culata = move_toward(culata, 0, dt * 1.4)
	destello = maxf(0, destello - dt)
	sonido_llama = maxf(0, sonido_llama - dt)
	esquiva = maxf(0, esquiva - dt)
	cadencia = cadencia - dt if cadencia > 0 else 0.0
	if recarga > 0:
		recarga -= dt
		if recarga <= 0: terminar_recarga()
	if slide <= 0:
		velocidad = velocidad.move_toward(move.limit_length() * 5.28 * minf(1.7, 1 + 0.1 * mejoras[2]), dt * 36)
		if aim.length_squared() > 0.02: mira = aim.normalized()
		elif move.length_squared() > 0.12 and !fire:
			mira = mira.rotated(clampf(mira.angle_to(move), - dt * 12.0, dt * 12.0))
	else:
		slide = maxf(0, slide - dt)
		velocidad = curso * (8.0 + slide * 18)
		if slide <= 0: velocidad = velocidad.limit_length(5.5)
	var anterior = pos
	pos = barrio.mover(pos, velocidad * dt, 0.36)
	var recorrido = anterior.distance_to(pos)
	corriendo = lerpf(corriendo, clampf(recorrido / (dt * 5.0), 0, 1), minf(1, dt * 18))
	paso += recorrido * 3.86
	paso_sonido += recorrido
	if paso_sonido > 1.15 and slide <= 0:
		paso_sonido = 0
		suena("paso", -19, rng.randf_range(1.06, 1.32))
	barrio.actualizar(pos)
	if fire and cadencia <= 0 and recarga <= 0 and slide <= 0: B.disparar(self)
	if !fire: cadencia = maxf(cadencia, 0)
	B.actualizar(self, dt)
	if fase == "fin": return
	temporizador_objetos -= dt
	if temporizador_objetos <= 0:
		temporizador_objetos = 0.075
		recoger()
	if fase == "respiro":
		pausa -= dt
		if pausa < 1e-06: empezar_ola(ronda + 1)
		return
	var antes = C.segundos(tiempo)
	tiempo += dt
	puntos += (C.segundos(tiempo) - antes) * 10
	reloj_ola += dt
	sin_bajas += dt
	sin_refuerzos += dt
	if en_combo > 0:
		en_combo -= dt
		if en_combo < 1e-06: combo = 0
	var cupo = C.cupo(ronda)
	var meta = mini(cupo, int((cupo - 1) * (reloj_ola + 1e-06) / C.DURACION) + 1)
	if salieron < meta and enemigos.size() < C.TOPE_ACTIVOS:
		H.crear(self, H.elegir(self))
		salieron += 1
	if sin_bajas >= 12.0 and sin_refuerzos >= 5.0 and enemigos.size() < C.TOPE_ACTIVOS - 1:
		H.crear(self, 1)
		sin_refuerzos = 0
	if ronda % 3 == 0 and !refuerzo_entregado and reloj_ola >= 10:
		refuerzo_entregado = true
		var lugar = barrio.cerca_libre((pos + Vector2.RIGHT.rotated(rng.randf_range(0, TAU)) * 14).clamp(Vector2(-34, -34), Vector2(34, 34)), 1.0)
		soltar(lugar, 8, 0)
		informar("SUMINISTROS  •  Sigue la señal ámbar", 3.0)
	H.actualizar(self, dt)
	if fase == "fin": return
	if salieron >= cupo and enemigos.is_empty() and reloj_ola >= C.DURACION - 1e-06:
		completar()

func completar():
	puntos += 100 * ronda
	combo = 0
	en_combo = 0
	evento = 0
	proyectiles.clear()
	zonas.clear()
	jefe = null
	suena("botin", -4, 1.35)
	pausa = C.DESCANSO
	fase = "respiro"
	titulo("ZONA DESPEJADA", "+%d PUNTOS" % (100 * ronda), 1.9)
	if ronda % 5 == 3 or ronda % 5 == 0:
		fase = "mejora"
		opciones.clear()
		var bolsa = []
		for i in range(7):
			if i in [2, 4, 5, 6] and mejoras[i] >= 5: continue
			bolsa.append(i)
		for i in range(3): opciones.append(bolsa.pop_at(rng.randi_range(0, bolsa.size() - 1)))

func elegir(i: int):
	if fase != "mejora" or i < 0 or i >= opciones.size(): return
	var id = opciones[i]
	mejoras[id] += 1
	if id == 3:
		max_vida += 25
		vida += 25
	fase = "respiro"
	informar(C.MEJORAS[id][0].to_upper() + "  +1")
	suena("botin", 0, 1.08)
	opciones.clear()

func esquivar(m: Vector2):
	if esquiva > 0 or slide > 0: return
	curso = m.normalized() if m.length() > 0.12 else mira
	slide = 0.32
	esquiva = espera()
	inmu = maxf(inmu, 0.27)
	suena("paso", -6, 0.72)
	efecto("deslizar", pos, curso, 0.34)

func espera() -> float:
	return 2.45 * pow(0.8, mejoras[5])

func herir(dano: int, causa: String, desde: Vector2):
	if inmu > 0 or fase != "accion": return
	var absorbe = mini(escudo, dano)
	escudo -= absorbe
	vida = maxi(0, vida - dano + absorbe)
	ultimo_dano = causa
	inmu = 0.54
	impactos = 1
	temblor = 0.19
	efecto("dano", pos, desde, 0.62, dano)
	suena("golpe", -4, 0.84)
	vibrar.emit(48)
	if vida <= 0:
		fase = "fin"
		suena("grunido", -5, 0.59)

func registrar(z: Dictionary, idarma: int):
	bajas += 1
	por_tipo[z.tipo] += 1
	if idarma >= 0: por_arma[idarma] += 1
	sin_bajas = 0
	combo += 1
	en_combo = 3.0
	var valor = C.ENEMIGOS[z.tipo][4] * multiplicador()
	puntos += roundi(valor)
	if z.tipo >= 8 and jefe != null and jefe.uid == z.uid: jefe = null
	if cadaveres.size() >= 28: cadaveres.pop_front()
	cadaveres.append({"p": z.p, "dir": z.dir, "tipo": z.tipo, "t": 7.0})
	efecto("baja", z.p, z.dir, 0.6, valor, z.tipo)
	if rng.randf() < 0.18: suena("grito", -15, rng.randf_range(0.62, 1.15))
	if z.tipo >= 8:
		soltar(z.p, 8, 0)
		informar("JEFE ELIMINADO  +%d" % valor)
	elif botines.size() < 72 and rng.randf() < 0.115:
		var t = rng.randf()
		soltar(z.p, 1 if t < 0.69 else (3 if t < 0.85 else 5), 0 if t < 0.85 else rng.randi_range(0, 2))

func multiplicador() -> float:
	return 2.0 if combo >= 10 else (1.5 if combo >= 5 else 1.0)

func cambiar_a(i: int):
	if i < 0 or i > 2 or armas[i] < 0 or slot == i: return
	slot = i
	recarga = 0
	cadencia = maxf(cadencia, 0.18)
	suena("clic", -6, 1.15)
	if cartuchos[arma] <= 0: recargar()

func cambiar():
	for n in range(1, 4):
		var i = (slot + n) % 3
		if armas[i] >= 0:
			cambiar_a(i)
			return

func recargar():
	var a = C.ARMAS[arma]
	if recarga > 0 or cartuchos[arma] >= a[1]: return
	if arma != 0 and municion[a[2]] <= 0:
		if cartuchos[arma] == 0:
			cambiar_a(2)
			informar("SIN RESERVA  •  Pistola de emergencia")
		return
	recarga_total = a[5] / (1 + 0.25 * mejoras[0])
	recarga = recarga_total
	suena("carga", -5, clampf(1.5 / recarga, 0.78, 1.34))

func terminar_recarga():
	recarga = 0
	var a = C.ARMAS[arma]
	var cuantos = a[1] - cartuchos[arma]
	if arma != 0:
		cuantos = mini(cuantos, municion[a[2]])
		municion[a[2]] -= cuantos
	cartuchos[arma] += cuantos

func cambiar_bomba():
	for i in range(1, 4):
		var t = (tipo_granada + i) % 3
		if nadas[t] > 0:
			tipo_granada = t
			informar(C.ARROJABLE[t].to_upper(), 0.82)
			return

func lanzar(destino: Vector2):
	if retardo_bomba > 0: return
	if nadas[tipo_granada] <= 0:
		informar("SIN EXPLOSIVOS")
		return
	nadas[tipo_granada] -= 1
	retardo_bomba = 0.62
	if tipo_granada == 2:
		if minas.size() >= 12: minas.pop_front()
		minas.append({"p": pos, "t": 0.48})
	else:
		var v = (destino - pos).limit_length(10.0)
		if v.length() < 0.8: v = mira * 6.5
		var alcance = barrio.rayar(pos, v.normalized(), v.length(), 0.04)
		var fin = pos + v.normalized() * maxf(0, alcance - 0.1)
		B.proyectil(self, pos, fin, tipo_granada, 0.3 + alcance / 19.0, 0)
	suena("metal", -3, 0.76)
	if nadas[tipo_granada] == 0: cambiar_bomba()

func soltar(p: Vector2, tipo: int, id: int, mag: int = -1):
	if botines.size() >= 84: botines.pop_front()
	ultimo_id += 1
	botines.append({"uid": ultimo_id, "p": barrio.cerca_libre(p, 0.48), "tipo": tipo, "id": id, "mag": mag})

func reponer():
	if botines.size() >= 68: return
	for j in range(12):
		var p = Vector2(rng.randf_range(-36, 36), rng.randf_range(-36, 36))
		if !barrio.libre(p, 0.9) or p.distance_to(pos) < 5: continue
		var ok = true
		for otro in botines:
			if p.distance_squared_to(otro.p) < 6: ok = false
		if !ok: continue
		var t = rng.randf()
		if t < 0.24: soltar(p, 0, rng.randi_range(1, 7))
		elif t < 0.53: soltar(p, 1, 0 if rng.randf() < 0.68 else rng.randi_range(1, 6))
		elif t < 0.74: soltar(p, rng.randi_range(2, 4), 0)
		elif t < 0.91: soltar(p, 5, rng.randi_range(0, 2))
		else: soltar(p, rng.randi_range(6, 7), 0)
		return

func cargar(id: int) -> bool:
	if id == 0: return false
	var antes = municion[id]
	municion[id] = mini(C.TOPE[id], antes + roundi(C.CAJA[id] * (1 + 0.3 * mejoras[6])))
	return antes < municion[id]

func usar(item: Dictionary) -> bool:
	var id = int(item.id)
	match int(item.tipo):
		1:
			if id != 0: return cargar(id)
			var hay = false
			var calibres = []
			for i in armas:
				if i > 0 and !calibres.has(C.ARMAS[i][2]):
					calibres.append(C.ARMAS[i][2])
					hay = cargar(C.ARMAS[i][2]) or hay
			return hay
		2, 3:
			if vida >= max_vida: return false
			vida = mini(max_vida, vida + (50 if item.tipo == 2 else 22))
		4:
			if escudo >= 100: return false
			escudo = mini(100, escudo + 50)
		5:
			if nadas[id] >= 5: return false
			nadas[id] += 1
			tipo_granada = id
		6, 7:
			if carga_especial > 0: return false
			especial = item.tipo
			carga_especial = 24
		8:
			for i in range(1, 7): cargar(i)
			vida = mini(max_vida, vida + 50)
			escudo = mini(100, escudo + 40)
			nadas[0] = mini(5, nadas[0] + 2)
			tipo_granada = 0
			especial = 7
			carga_especial = 45
		_: return false
	return true

func recoger():
	var mejor = 1.86
	var menor = 2.3
	objetivo_arma = null
	cerca = null
	for i in range(botines.size() - 1, -1, -1):
		var it = botines[i]
		var d = pos.distance_to(it.p)
		if d > 2.3 or !barrio.visible(pos, it.p): continue
		if it.tipo == 0:
			if d < mejor:
				objetivo_arma = it
				mejor = d
		elif d < 1.04 and usar(it):
			informar("+ " + C.botin_nombre(it).to_upper(), 1.24)
			botines.remove_at(i)
			suena("botin", -7, 1.1)
		elif d < menor:
			menor = d
			cerca = it
	if baliza != null:
		if pos.distance_to(baliza.p) < 0.8 or (baliza.uid > 0 and !botines.has(baliza)): baliza = null

func recoger_arma():
	var it = objetivo_arma
	if it == null or !botines.has(it) or pos.distance_to(it.p) > 2: return
	var id = it.id
	var lugar = armas.find(id)
	if lugar < 0:
		botines.erase(it)
		lugar = armas.find(-1)
		if lugar < 0: lugar = slot if slot != 2 else 0
		var anterior = armas[lugar]
		if anterior >= 0: soltar(it.p, 0, anterior, cartuchos[anterior])
		armas[lugar] = id
		cartuchos[id] = it.mag if it.mag >= 0 else C.ARMAS[id][1]
		if it.mag < 0: cargar(C.ARMAS[id][2])
	else:
		var calibre = C.ARMAS[id][2]
		var extra = it.mag if it.mag >= 0 else C.ARMAS[id][1]
		if extra == 0 or municion[calibre] >= C.TOPE[calibre]:
			informar("ARMA VACÍA" if extra == 0 else "RESERVA LLENA")
			return
		municion[calibre] = mini(C.TOPE[calibre], municion[calibre] + extra)
		botines.erase(it)
	recarga = 0
	slot = lugar
	cadencia = 0.16
	if cartuchos[id] == 0: recargar()
	objetivo_arma = null
	if baliza != null and baliza.uid == it.uid: baliza = null
	informar(C.ARMAS[id][0].to_upper())
	suena("carga", -4, 1.23)
