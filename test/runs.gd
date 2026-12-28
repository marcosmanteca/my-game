extends SceneTree
## Display-independent tests for the source project and Android resources.
## Tests use fixed seeds. Normal gameplay remains randomized.

const Partida = preload("res://src/game/run.gd")
const Catalogo = preload("res://src/game/catalog.gd")
const Horda = preload("res://src/game/horde.gd")
const Balistica = preload("res://src/game/ballistics.gd")
const Perfil = preload("res://src/game/profile.gd")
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
	var informe = {"checks": pruebas, "failures": fallos, "simulations": huellas}
	print("DISTRICT_ZERO_RESULT ", JSON.stringify(informe))
	quit(0 if fallos.is_empty() else 1)

func recursos(barrio):
	comprobar(barrio.props.size() == 121, "The map contains 121 objects")
	comprobar(barrio.solidos.size() == 74, "The map contains 74 solid interior obstacles")
	comprobar(barrio.libre(Vector2.ZERO, 0.36), "The spawn point is clear")
	comprobar(not barrio.libre(Vector2(-16, -16), 0.36), "The first building blocks movement")
	comprobar(not barrio.visible(Vector2.ZERO, Vector2(-16, -16)), "The first building blocks sight")
	comprobar(barrio.ruta.size() == 81 * 81 and barrio.distancia[barrio.objetivo] == 0, "Pathfinding field")
	comprobar(barrio.mover(Vector2.ZERO, Vector2(70, 0), 0.36).x < 39.9, "Exterior boundary")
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
	comprobar(piezas.size() == 75, "75 uniquely named 3D pieces")
	comprobar(vertices == 64098 and colores == vertices, "All vertices have color data")
	comprobar(triangulos == 34296, "Mesh topology")
	for prop in barrio.props:
		var id = prop.model + str(int(prop.style))
		comprobar(piezas.has(id), "Required map piece: " + id)
	for i in range(Catalogo.ARMAS.size()):
		comprobar(piezas.has("gun" + str(i)), "Weapon model %d" % i)
	for i in range(Catalogo.ENEMIGOS.size()):
		comprobar(piezas.has("zbody%d" % i) and piezas.has("zarm%dL" % i) and piezas.has("zarm%dR" % i), "Infected model %d" % i)
	kit.free()

func inventario(g):
	comprobar(g.arma == 1 and g.armas == [1, -1, 0], "Starting loadout")
	comprobar(g.barriles.size() == 20 and g.nadas == [2, 0, 0], "Starting barrels and grenades")
	g.mira = Vector2.RIGHT
	var enemigo = Horda.crear(g, 0, Vector2(2, 0))
	Balistica.disparar(g)
	comprobar(g.cartuchos[1] == 29 and g.tiros[1] == 1 and enemigo.hp < enemigo.max_hp, "Firing and damage")
	g.recargar()
	comprobar(g.recarga > 0, "Reload duration")
	g.terminar_recarga()
	comprobar(g.cartuchos[1] == 30 and g.municion[1] == 119, "Reload consumes reserve ammo")
	g.cartuchos[1] = 0
	g.municion[1] = 0
	g.recargar()
	comprobar(g.arma == 0, "Backup pistol")
	g.soltar(g.pos, 0, 2)
	g.recoger()
	g.recoger_arma()
	comprobar(g.arma == 2 and g.armas == [1, 2, 0], "Shotgun pickup")
	g.escudo = 5
	g.herir(10, "test", Vector2.RIGHT)
	comprobar(g.vida == 95 and g.escudo == 0, "Armor absorbs damage")
	g.herir(15, "test", Vector2.RIGHT)
	comprobar(g.vida == 95, "Invulnerability after damage")
	g.inmu = 0
	g.esquivar(Vector2.UP)
	comprobar(g.slide > 0 and g.inmu > 0 and g.esquiva > 0, "Dodge")
	g.lanzar(Vector2(4, 0))
	comprobar(g.nadas[0] == 1 and g.proyectiles.size() == 1, "Grenade throw")
	g.retardo_bomba = 0
	g.usar({"tipo": 5, "id": 2})
	g.lanzar(Vector2.ZERO)
	comprobar(g.minas.size() == 1 and g.nadas[2] == 0, "Mine placement")
	g.inmu = 0
	g.herir(200, "test", Vector2.LEFT)
	comprobar(g.fase == "fin" and g.vida == 0, "Run ends")
	for id in range(Catalogo.ARMAS.size()):
		var arma = Partida.new(53 + id)
		arma.armas[0] = id
		arma.cartuchos[id] = 2
		Balistica.disparar(arma)
		comprobar(arma.tiros[id] == 1 and arma.cartuchos[id] == 1, "Ammo consumption for weapon %d" % id)

func oleadas():
	var g = Partida.new(100)
	comprobar(Catalogo.cupo(1) == 24 and Catalogo.cupo(2) == 30 and Catalogo.cupo(30) == 100, "Wave spawn quota")
	for n in [5, 10, 15, 20]:
		g.enemigos.clear()
		g.empezar_ola(n)
		comprobar(g.jefe != null and g.jefe.tipo == 8 + (n / 5 - 1) % 3, "Boss in wave %d" % n)
	g.enemigos.clear()
	for n in [6, 9, 12]:
		g.empezar_ola(n)
		comprobar(g.evento == (n - 3) / 3, "Special event in wave %d" % n)
	g.empezar_ola(3)
	g.salieron = Catalogo.cupo(3)
	g.reloj_ola = Catalogo.DURACION
	g.siguiente(PASO, Vector2.ZERO, Vector2.RIGHT, false)
	comprobar(g.fase == "mejora" and g.opciones.size() == 3, "Offer three upgrades")
	var mejora = g.opciones[1]
	g.elegir(1)
	comprobar(g.fase == "respiro" and g.mejoras[mejora] == 1, "Select an upgrade")
	for i in range(480):
		g.siguiente(PASO, Vector2.ZERO, Vector2.RIGHT, false)
	comprobar(g.fase == "accion" and g.ronda == 4, "Start after an eight-second intermission")
	g.enemigos.clear()
	for i in range(50):
		Horda.crear(g, i % 11)
	comprobar(g.enemigos.size() == 48, "Concurrent infected cap")

func guardar_perfil():
	var p = Perfil.new()
	p.ruta = "user://test_profile_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var g = Partida.new(51)
	g.puntos = 341
	g.ronda = 3
	g.tiempo = 65.2
	g.bajas = 8
	g.por_arma[0] = 8
	g.por_tipo[0] = 8
	g.tiros[0] = 13
	comprobar(p.registrar(g) and p.guardar(), "First records write")
	var p2 = Perfil.new()
	p2.ruta = p.ruta
	p2.cargar()
	comprobar(p2.record.puntos == 341 and p2.record.tiempo == 65 and p2.record.tiros[0] == 13, "Read the profile")
	p2.ajustes.zurdo = true
	comprobar(p2.guardar() and FileAccess.file_exists(p.ruta + ".bak"), "Create backup")
	var archivo = FileAccess.open(p.ruta, FileAccess.WRITE)
	archivo.store_string("{")
	archivo.close()
	p2.cargar()
	comprobar(p2.usar_respaldo and p2.record.total == 8 and not p2.ajustes.zurdo, "Recover from truncated JSON")
	comprobar(p2.guardar() and not p2.usar_respaldo, "Write after loading the backup")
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
	comprobar(pasos > 900 and g.puntos > 0 and g.bajas > 0, "Simulation progresses with shots and kills")
	comprobar(max_enemigos <= Catalogo.TOPE_ACTIVOS and g.pos.is_finite(), "Valid simulation state")
	return {"seed": semilla, "steps": pasos, "score": g.puntos, "kills": g.bajas,
		"wave": g.ronda, "health": g.vida, "sha256": resumen.finish().hex_encode()}

func ataques():
	# Use the open central corridor to test both phases of each attack.
	var barrio = Partida.new(70).barrio
	var acciones = ["morder", "morder", "morder", "estallar", "escupir", "morder",
		"cargar", "llamar", "golpe", "crias", "cargar"]
	for tipo in range(acciones.size()):
		var g = Partida.new(71 + tipo, barrio)
		var d := 0.7 if tipo in [0, 1, 2, 3, 5] else (2.5 if tipo == 8 else 4.0)
		var z = Horda.crear(g, tipo, Vector2.RIGHT * d)
		comprobar(Horda.preparar(g, z, d) and z.estado == acciones[tipo], "Prepare attack %d" % tipo)
		Horda.resolver(g, z)
		match tipo:
			0, 1, 2, 5:
				comprobar(g.vida == 100 - z.dano and z.estado == "reposo", "Bite and recovery %d" % tipo)
			3:
				comprobar(z.hp < 0 and g.vida == 70, "Detonation near the player")
			4:
				comprobar(g.proyectiles.size() == 1, "Acid projectile")
				Balistica.actualizar(g, 1.0)
				comprobar(g.vida == 92 and g.zonas.size() == 1, "Acid pool damage")
			6, 10:
				comprobar(z.estado == "carrera" and z.meta.x < 0, "Charge trajectory %d" % tipo)
				if tipo == 10:
					comprobar(Horda.preparar(g, z, d) and z.estado == "saltar", "The Mutant alternates with a jump")
					Horda.resolver(g, z)
					comprobar(z.p.distance_to(g.pos) < 0.1 and g.vida < 100, "The Mutant lands")
			7:
				comprobar(g.apoyos == 2 and g.enemigos.size() == 3, "Screamer reinforcements")
			8:
				comprobar(g.vida == 100 - z.dano and g.temblor > 0, "Demolisher slam")
			9:
				comprobar(g.enemigos.size() == 5, "Four hatchlings from the Matriarch")
				comprobar(Horda.preparar(g, z, d) and z.estado == "acido", "The Matriarch alternates attacks")
				Horda.resolver(g, z)
				comprobar(g.proyectiles.size() == 3, "Acid spread")
	var juego = Partida.new(101, barrio)
	for n in range(10):
		var blanco = Horda.crear(juego, 0, Vector2.RIGHT * 3)
		Balistica.impacto(juego, blanco, 100, 1)
		comprobar(juego.multiplicador() == (1.0 if n < 4 else (1.5 if n < 9 else 2.0)), "Kill streak of %d" % (n + 1))
	comprobar(juego.por_tipo[0] == 10 and juego.por_arma[1] == 10, "Counts by weapon and enemy type")
	juego.en_combo = PASO
	juego.siguiente(PASO, Vector2.ZERO, Vector2.RIGHT, false)
	comprobar(juego.combo == 0, "Streak expires")
	juego.barriles = [{"p": Vector2(3, 0), "hp": 18}, {"p": Vector2(4, 0), "hp": 18}]
	Balistica.explotar(juego, Vector2(3, 0), 0.5, 25, 1)
	comprobar(juego.barriles[0].hp == 0 and juego.barriles[1].hp == 0, "Chain explosion")

func consumibles():
	var g = Partida.new(91)
	comprobar(not g.usar({"tipo": 2, "id": 0}), "Leave the medkit when already at full health")
	g.vida = 34
	comprobar(g.usar({"tipo": 3, "id": 0}) and g.vida == 56, "Heal with bandages")
	comprobar(g.usar({"tipo": 2, "id": 0}) and g.vida == 100, "Healing cap")
	comprobar(g.usar({"tipo": 4, "id": 0}) and g.escudo == 50, "Armor pickup")
	comprobar(g.usar({"tipo": 6, "id": 0}) and g.carga_especial == 24, "Armor-piercing ammo")
	comprobar(not g.usar({"tipo": 7, "id": 0}) and g.especial == 6, "Keep active special ammo")
	comprobar(g.usar({"tipo": 8, "id": 0}) and g.escudo == 90 and g.carga_especial == 45 and g.especial == 7, "Supply crate")
	g.municion[1] = 298
	comprobar(g.cargar(1) and g.municion[1] == 300 and not g.cargar(1), "9 mm reserve cap")
	var objetivo = Horda.crear(g, 2, Vector2(3, 0))
	g.usar({"tipo": 5, "id": 1})
	g.lanzar(objetivo.p)
	Balistica.actualizar(g, 0.9)
	comprobar(objetivo.ardiendo > 0 and g.zonas[0].tipo == 1, "Molotov and burn damage")
	g.retardo_bomba = 0
	g.usar({"tipo": 5, "id": 2})
	g.lanzar(g.pos)
	var proximo = Horda.crear(g, 0, Vector2(0, 1))
	Balistica.actualizar(g, 0.25)
	comprobar(g.minas.size() == 1 and proximo.hp > 0, "Mine arming duration")
	Balistica.actualizar(g, 0.25)
	comprobar(g.minas.is_empty() and proximo.hp <= 0, "Mine detonation")
