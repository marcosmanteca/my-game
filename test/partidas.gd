extends SceneTree
## Pruebas independientes de pantalla. Se ejecutan también contra los recursos de una APK.
## Las partidas usan semillas fijas. El juego conserva su aleatoriedad normal.

const Partida = preload("res://src/game/partida.gd")
const Catalogo = preload("res://src/game/catalogo.gd")
const Horda = preload("res://src/game/horda.gd")
const Balistica = preload("res://src/game/balistica.gd")
const Perfil = preload("res://src/game/perfil.gd")
const PASO = 1.0 / 60.0

var fallos: Array[String] = []
var pruebas := 0

func comprobar(ok: bool, mensaje: String) -> void:
	pruebas += 1
	if not ok:
		fallos.append(mensaje)
		push_error(mensaje)

func _initialize():
	call_deferred("ejecutar")

func ejecutar():
	var juego = Partida.new(103)
	recursos(juego.barrio)
	inventario(juego)
	oleadas()
	ataques()
	consumibles()
	guardar_perfil()
	var huellas = []
	for semilla in [17, 103, 2026]:
		huellas.append(simular(semilla))
	var informe = {"pruebas": pruebas, "fallos": fallos, "simulaciones": huellas}
	print("DISTRITO_RESULTADO ", JSON.stringify(informe))
	quit(0 if fallos.is_empty() else 1)

func recursos(barrio):
	comprobar(barrio.props.size() == 121, "El mapa contiene 121 objetos")
	comprobar(barrio.solidos.size() == 74, "Hay 74 obstáculos interiores sólidos")
	comprobar(barrio.libre(Vector2.ZERO, 0.36), "La posición inicial está despejada")
	comprobar(not barrio.libre(Vector2(-16, -16), 0.36), "El primer edificio bloquea el paso")
	comprobar(not barrio.visible(Vector2.ZERO, Vector2(-16, -16)), "El primer edificio bloquea la visión")
	comprobar(barrio.ruta.size() == 81 * 81 and barrio.distancia[barrio.objetivo] == 0, "Campo de rutas")
	comprobar(barrio.mover(Vector2.ZERO, Vector2(70, 0), 0.36).x < 39.9, "Límite exterior")
	var kit = load("res://assets/models/kit.glb").instantiate()
	var piezas = {}
	var vertices = 0
	var triangulos = 0
	var colores = 0
	for nodo in kit.find_children("*", "MeshInstance3D", true, false):
		piezas[str(nodo.name)] = true
		var malla = nodo.mesh
		for i in malla.get_surface_count():
			var datos = malla.surface_get_arrays(i)
			vertices += datos[Mesh.ARRAY_VERTEX].size()
			if datos[Mesh.ARRAY_COLOR] != null:
				colores += datos[Mesh.ARRAY_COLOR].size()
			triangulos += datos[Mesh.ARRAY_INDEX].size() / 3
	comprobar(piezas.size() == 75, "75 piezas 3D con nombres distintos")
	comprobar(vertices == 64098 and colores == vertices, "Todos los vértices tienen color")
	comprobar(triangulos == 34296, "Topología de las mallas")
	for prop in barrio.props:
		var id = prop.model + str(int(prop.style))
		comprobar(piezas.has(id), "El mapa requiere la pieza " + id)
	for i in range(Catalogo.ARMAS.size()):
		comprobar(piezas.has("gun" + str(i)), "Modelo de arma %d" % i)
	for i in range(Catalogo.ENEMIGOS.size()):
		comprobar(piezas.has("zbody%d" % i) and piezas.has("zarm%dL" % i) and piezas.has("zarm%dR" % i), "Modelo de infectado %d" % i)
	kit.free()

func inventario(g):
	comprobar(g.arma == 1 and g.armas == [1, -1, 0], "Equipo inicial")
	comprobar(g.barriles.size() == 20 and g.nadas == [2, 0, 0], "Barriles y granadas de inicio")
	g.mira = Vector2.RIGHT
	var enemigo = Horda.crear(g, 0, Vector2(2, 0))
	Balistica.disparar(g)
	comprobar(g.cartuchos[1] == 29 and g.tiros[1] == 1 and enemigo.hp < enemigo.max_hp, "Disparo y daño")
	g.recargar()
	comprobar(g.recarga > 0, "Tiempo de recarga")
	g.terminar_recarga()
	comprobar(g.cartuchos[1] == 30 and g.municion[1] == 119, "Recarga con consumo de reserva")
	g.cartuchos[1] = 0
	g.municion[1] = 0
	g.recargar()
	comprobar(g.arma == 0, "Pistola de emergencia")
	g.soltar(g.pos, 0, 2)
	g.recoger()
	g.recoger_arma()
	comprobar(g.arma == 2 and g.armas == [1, 2, 0], "Recogida de escopeta")
	g.escudo = 5
	g.herir(10, "prueba", Vector2.RIGHT)
	comprobar(g.vida == 95 and g.escudo == 0, "Absorción del chaleco")
	g.herir(15, "prueba", Vector2.RIGHT)
	comprobar(g.vida == 95, "Invulnerabilidad tras impacto")
	g.inmu = 0
	g.esquivar(Vector2.UP)
	comprobar(g.slide > 0 and g.inmu > 0 and g.esquiva > 0, "Esquiva")
	g.lanzar(Vector2(4, 0))
	comprobar(g.nadas[0] == 1 and g.proyectiles.size() == 1, "Lanzamiento de granada")
	g.retardo_bomba = 0
	g.usar({"tipo": 5, "id": 2})
	g.lanzar(Vector2.ZERO)
	comprobar(g.minas.size() == 1 and g.nadas[2] == 0, "Colocación de mina")
	g.inmu = 0
	g.herir(200, "prueba", Vector2.LEFT)
	comprobar(g.fase == "fin" and g.vida == 0, "Fin de partida")
	for id in range(Catalogo.ARMAS.size()):
		var arma = Partida.new(53 + id)
		arma.armas[0] = id
		arma.cartuchos[id] = 2
		Balistica.disparar(arma)
		comprobar(arma.tiros[id] == 1 and arma.cartuchos[id] == 1, "Consumo del arma %d" % id)

func oleadas():
	var g = Partida.new(100)
	comprobar(Catalogo.cupo(1) == 24 and Catalogo.cupo(2) == 30 and Catalogo.cupo(30) == 100, "Cupo de oleadas")
	for n in [5, 10, 15, 20]:
		g.enemigos.clear()
		g.empezar_ola(n)
		comprobar(g.jefe != null and g.jefe.tipo == 8 + (n / 5 - 1) % 3, "Jefe de la oleada %d" % n)
	g.enemigos.clear()
	for n in [6, 9, 12]:
		g.empezar_ola(n)
		comprobar(g.evento == (n - 3) / 3, "Evento especial de la oleada %d" % n)
	g.empezar_ola(3)
	g.salieron = Catalogo.cupo(3)
	g.reloj_ola = Catalogo.DURACION
	g.siguiente(PASO, Vector2.ZERO, Vector2.RIGHT, false)
	comprobar(g.fase == "mejora" and g.opciones.size() == 3, "Oferta de tres mejoras")
	var mejora = g.opciones[1]
	g.elegir(1)
	comprobar(g.fase == "respiro" and g.mejoras[mejora] == 1, "Elección de mejora")
	for i in range(480):
		g.siguiente(PASO, Vector2.ZERO, Vector2.RIGHT, false)
	comprobar(g.fase == "accion" and g.ronda == 4, "Inicio tras ocho segundos de descanso")
	g.enemigos.clear()
	for i in range(50):
		Horda.crear(g, i % 11)
	comprobar(g.enemigos.size() == 48, "Límite simultáneo de infectados")

func guardar_perfil():
	var p = Perfil.new()
	p.ruta = "user://prueba_perfil_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var g = Partida.new(51)
	g.puntos = 341
	g.ronda = 3
	g.tiempo = 65.2
	g.bajas = 8
	g.por_arma[0] = 8
	g.por_tipo[0] = 8
	g.tiros[0] = 13
	comprobar(p.registrar(g) and p.guardar(), "Primera escritura de récords")
	var p2 = Perfil.new()
	p2.ruta = p.ruta
	p2.cargar()
	comprobar(p2.record.puntos == 341 and p2.record.tiempo == 65 and p2.record.tiros[0] == 13, "Lectura del perfil")
	p2.ajustes.zurdo = true
	comprobar(p2.guardar() and FileAccess.file_exists(p.ruta + ".bak"), "Creación de respaldo")
	var archivo = FileAccess.open(p.ruta, FileAccess.WRITE)
	archivo.store_string("{")
	archivo.close()
	p2.cargar()
	comprobar(p2.usar_respaldo and p2.record.total == 8 and not p2.ajustes.zurdo, "Recuperación ante JSON truncado")
	comprobar(p2.guardar() and not p2.usar_respaldo, "Reescritura tras recuperación")
	for ext in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(p.ruta + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p.ruta + ext))

func simular(semilla: int) -> Dictionary:
	var g = Partida.new(semilla)
	var resumen = HashingContext.new()
	resumen.start(HashingContext.HASH_SHA256)
	var pasos = 0
	var max_enemigos = 0
	for i in range(3600):
		if g.fase == "fin":
			break
		if g.fase == "mejora":
			g.elegir(0)
		var andar = Vector2.RIGHT.rotated(floori(i / 90.0) * PI / 2.0) * 0.62
		var mirar = andar
		var distancia = INF
		for z in g.enemigos:
			var d = g.pos.distance_to(z.p)
			if d < distancia and g.barrio.visible(g.pos, z.p):
				distancia = d
				mirar = g.pos.direction_to(z.p)
		if i % 400 == 240:
			g.esquivar(andar)
		if i in [370, 920]:
			g.lanzar(g.pos + mirar * 6.0)
		if i == 1500 or i == 2100:
			g.cambiar()
		g.siguiente(PASO, andar, mirar, distancia < 13.0)
		g.centro = g.pos
		max_enemigos = maxi(max_enemigos, g.enemigos.size())
		pasos += 1
		if i % 30 == 0 or g.fase == "fin":
			resumen.update(var_to_bytes([i, g.rng.state, g.pos, g.mira, g.vida, g.tiempo,
				g.enemigos, g.botines, g.proyectiles, g.barriles, g.zonas, g.fx,
				g.fase, g.ronda, g.bajas, g.puntos, g.cartuchos, g.municion, g.tiros]))
	comprobar(pasos > 900 and g.puntos > 0 and g.bajas > 0, "La simulación avanza con disparos y bajas")
	comprobar(max_enemigos <= Catalogo.TOPE_ACTIVOS and g.pos.is_finite(), "Estado válido durante la simulación")
	return {"semilla": semilla, "pasos": pasos, "puntos": g.puntos, "bajas": g.bajas,
		"ronda": g.ronda, "vida": g.vida, "sha256": resumen.finish().hex_encode()}

func ataques():
	# Distancias sobre el corredor libre del centro. Se prueban las dos fases de cada ataque.
	var barrio = Partida.new(70).barrio
	var acciones = ["morder", "morder", "morder", "estallar", "escupir", "morder",
		"cargar", "llamar", "golpe", "crias", "cargar"]
	for tipo in range(acciones.size()):
		var g = Partida.new(71 + tipo, barrio)
		var d := 0.7 if tipo in [0, 1, 2, 3, 5] else (2.5 if tipo == 8 else 4.0)
		var z = Horda.crear(g, tipo, Vector2.RIGHT * d)
		comprobar(Horda.preparar(g, z, d) and z.estado == acciones[tipo], "Preparación del ataque %d" % tipo)
		Horda.resolver(g, z)
		match tipo:
			0, 1, 2, 5:
				comprobar(g.vida == 100 - z.dano and z.estado == "reposo", "Mordisco y recuperación %d" % tipo)
			3:
				comprobar(z.hp < 0 and g.vida == 70, "Detonación cerca del jugador")
			4:
				comprobar(g.proyectiles.size() == 1, "Disparo de ácido")
				Balistica.actualizar(g, 1.0)
				comprobar(g.vida == 92 and g.zonas.size() == 1, "Daño en el charco de ácido")
			6, 10:
				comprobar(z.estado == "carrera" and z.meta.x < 0, "Trayectoria de la embestida %d" % tipo)
				if tipo == 10:
					comprobar(Horda.preparar(g, z, d) and z.estado == "saltar", "El Mutante alterna el salto")
					Horda.resolver(g, z)
					comprobar(z.p.distance_to(g.pos) < 0.1 and g.vida < 100, "Aterrizaje del Mutante")
			7:
				comprobar(g.apoyos == 2 and g.enemigos.size() == 3, "Apoyos del Gritón")
			8:
				comprobar(g.vida == 100 - z.dano and g.temblor > 0, "Golpe del Demoledor")
			9:
				comprobar(g.enemigos.size() == 5, "Cuatro crías de la Matriarca")
				comprobar(Horda.preparar(g, z, d) and z.estado == "acido", "La Matriarca alterna el ataque")
				Horda.resolver(g, z)
				comprobar(g.proyectiles.size() == 3, "Ácido en abanico")
	var juego = Partida.new(101, barrio)
	for n in range(10):
		var blanco = Horda.crear(juego, 0, Vector2.RIGHT * 3)
		Balistica.impacto(juego, blanco, 100, 1)
		comprobar(juego.multiplicador() == (1.0 if n < 4 else (1.5 if n < 9 else 2.0)), "Racha de %d" % (n + 1))
	comprobar(juego.por_tipo[0] == 10 and juego.por_arma[1] == 10, "Recuento por arma y enemigo")
	juego.en_combo = PASO
	juego.siguiente(PASO, Vector2.ZERO, Vector2.RIGHT, false)
	comprobar(juego.combo == 0, "Fin de racha")
	juego.barriles = [{"p": Vector2(3, 0), "hp": 18}, {"p": Vector2(4, 0), "hp": 18}]
	Balistica.explotar(juego, Vector2(3, 0), 0.5, 25, 1)
	comprobar(juego.barriles[0].hp == 0 and juego.barriles[1].hp == 0, "Explosión encadenada")

func consumibles():
	var g = Partida.new(91)
	comprobar(not g.usar({"tipo": 2, "id": 0}), "Se mantiene el botiquín si la vida está completa")
	g.vida = 34
	comprobar(g.usar({"tipo": 3, "id": 0}) and g.vida == 56, "Curación con vendas")
	comprobar(g.usar({"tipo": 2, "id": 0}) and g.vida == 100, "Límite de curación")
	comprobar(g.usar({"tipo": 4, "id": 0}) and g.escudo == 50, "Recogida de chaleco")
	comprobar(g.usar({"tipo": 6, "id": 0}) and g.carga_especial == 24, "Munición perforante")
	comprobar(not g.usar({"tipo": 7, "id": 0}) and g.especial == 6, "No sustituir munición especial activa")
	comprobar(g.usar({"tipo": 8, "id": 0}) and g.escudo == 90 and g.carga_especial == 45 and g.especial == 7, "Caja de suministros")
	g.municion[1] = 298
	comprobar(g.cargar(1) and g.municion[1] == 300 and not g.cargar(1), "Límite de reserva de 9 mm")
	var objetivo = Horda.crear(g, 2, Vector2(3, 0))
	g.usar({"tipo": 5, "id": 1})
	g.lanzar(objetivo.p)
	Balistica.actualizar(g, 0.9)
	comprobar(objetivo.ardiendo > 0 and g.zonas[0].tipo == 1, "Molotov y daño incendiario")
	g.retardo_bomba = 0
	g.usar({"tipo": 5, "id": 2})
	g.lanzar(g.pos)
	var proximo = Horda.crear(g, 0, Vector2(0, 1))
	Balistica.actualizar(g, 0.25)
	comprobar(g.minas.size() == 1 and proximo.hp > 0, "Tiempo de activación de la mina")
	Balistica.actualizar(g, 0.25)
	comprobar(g.minas.is_empty() and proximo.hp <= 0, "Detonación de la mina")
