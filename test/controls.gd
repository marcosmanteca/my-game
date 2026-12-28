extends SceneTree
## Exercise the interface at a fixed timestep using taps on the drawn buttons.
## Requires a display. The argument after -- is the PNG output directory.

const PASO = 1.0 / 60.0
const Horda = preload("res://src/game/horde.gd")
var m
var carpeta := ""
var pruebas := 0
var fallos: Array[String] = []
var pantallas: Array[String] = []

func comprobar(ok: bool, mensaje: String) -> void:
	pruebas += 1
	if not ok:
		fallos.append(mensaje)
		push_error(mensaje)

func _initialize():
	call_deferred("probar")

func dibujar():
	m.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

func foto(panel: String, nombre: String):
	await dibujar()
	comprobar(m.panel == panel, "Panel " + panel)
	pantallas.append(nombre)
	if not carpeta.is_empty():
		var imagen := root.get_texture().get_image()
		comprobar(imagen != null and imagen.save_png(carpeta.path_join(nombre + ".png")) == OK, "Screenshot " + nombre)

func toque(id: int, punto: Vector2, presiona: bool):
	var evento := InputEventScreenTouch.new()
	evento.index = id
	evento.position = punto
	evento.pressed = presiona
	m._input(evento)

func mover(id: int, punto: Vector2):
	var evento := InputEventScreenDrag.new()
	evento.index = id
	evento.position = punto
	m._input(evento)

func tocar(accion: String):
	for boton in m.entrada.botones:
		if boton.accion != accion:
			continue
		var punto: Vector2 = boton.rect.get_center()
		comprobar(m.entrada.pulsado(punto) == accion, "Button " + accion)
		toque(4, punto, true)
		toque(4, punto, false)
		return
	comprobar(false, "Missing button " + accion +  " in " + m.panel)

func tecla(codigo: Key):
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	m._input(evento)

func avanzar(pasos: int):
	for i in range(pasos):
		m._physics_process(PASO)
		m._process(PASO)

func probar():
	if DisplayServer.get_name() == "headless":
		printerr("A display is required for interface tests.")
		quit(2)
		return
	var args = OS.get_cmdline_user_args()
	if not args.is_empty():
		carpeta = args[0]
		if DirAccess.make_dir_recursive_absolute(carpeta) != OK:
			printerr("Could not create the screenshots directory.")
			quit(2)
			return
	m = load("res://main.tscn").instantiate()
	m.perfil.ruta = "user://test_ui_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(m)
	# Use a controlled clock and ignore real mouse and keyboard events.
	m.set_physics_process(false)
	m.set_process(false)
	m.set_process_input(false)
	m.entrada.ultimo_toque = true
	m.t = 1.25
	m.tiempo_panel = 1.25
	await foto("inicio", "01-menu")
	comprobar(ProjectSettings.get_setting("application/config/name") == "Distrito Cero",
		"Spanish game title")
	comprobar(m.G.C.ARMAS[0][0] == "Pistola" and m.G.C.EVENTOS[1] == "Apagón",
		"Spanish weapon and event labels")
	comprobar(m.sfx.muestras.size() == 15 and not m.sfx.muestras.values().has(null), "Sound effects loaded")
	comprobar(m.sfx.voces.size() == 14 and m.sfx.ambiente.stream.loop, "Audio voices and ambience loop")
	tocar("opciones")
	await foto("opciones", "02-settings")
	tocar("aj_zurdo")
	comprobar(m.entrada.zurdo and m.entrada.centro_i.x > m.entrada.centro_d.x, "Left-handed controls")
	tocar("aj_zurdo")
	comprobar(not m.entrada.zurdo and not m.error_guardado, "Restore controls and save")
	tocar("volver")
	await dibujar()
	tocar("guia")
	await foto("guia", "03-guide")
	for i in [1, 2, 3]:
		tocar("pag" + str(i))
		await foto("guia", "0%d-guide-%d" % [3 + i, i])
		comprobar(m.pagina == i, "Guide tab %d" % i)
	tecla(KEY_ESCAPE)
	await dibujar()
	tocar("cifras")
	await foto("cifras", "07-records")
	tocar("volver")
	await dibujar()
	tocar("jugar")
	comprobar(m.panel == "carga", "Loading screen is shown")
	for i in range(3): await process_frame
	comprobar(m.panel == "juego" and m.g != null and m.mundo.visible, "Start a run through the menu")
	if m.g == null:
		await finalizar()
		return
	# Use a fixed seed after testing the normal random startup.
	m.g = m.G.new(12345, m.mapa)
	var g = m.g
	g.sonido.connect(m.sfx.tocar)
	g.vibrar.connect(m._vibrar)
	m.opciones()
	m.mundo.actualizar(g, m.ui.size, PASO, 0, false, true)
	avanzar(130)
	for i in range(6):
		var p = [Vector2(7, 0), Vector2(-4, 3), Vector2(6, -4), Vector2(-5, -4), Vector2(9, 3), Vector2(3, 5)][i]
		Horda.crear(g, i, g.barrio.cerca_libre(p, 0.6))
	var izq: Vector2 = m.entrada.centro_i
	var der: Vector2 = m.entrada.centro_d
	toque(1, izq, true)
	toque(2, der, true)
	mover(1, izq + Vector2(72, -12))
	mover(2, der + Vector2(74, 0))
	avanzar(32)
	comprobar(g.pos.x > 1.0 and g.tiros[1] > 0 and m.entrada.fuego, "Move and fire at the same time")
	await foto("juego", "08-combat")
	toque(1, izq, false)
	toque(2, der, false)
	comprobar(not m.entrada.fuego and m.entrada.movimiento == Vector2.ZERO, "Release both sticks")
	tocar("pausa")
	await dibujar()
	tocar("mapa")
	await dibujar()
	tocar("marcar")
	comprobar(g.baliza != null, "Set a waypoint on the map")
	await foto("mapa", "09-map")
	tocar("borrar_senal")
	comprobar(g.baliza == null, "Clear the waypoint")
	tocar("reanudar")
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var reloj = g.tiempo
	avanzar(10)
	comprobar(not m.activo and m.sfx.ambiente.stream_paused and reloj == g.tiempo, "Pause when the app loses focus")
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	comprobar(m.activo and not m.sfx.ambiente.stream_paused, "Restore focus and audio")
	await foto("pausa", "10-pause")
	tocar("confirmar")
	await foto("confirmar", "11-confirm")
	tocar("volver")
	tecla(KEY_ENTER)
	comprobar(m.panel == "juego", "Resume with Enter")
	tecla(KEY_R)
	comprobar(g.recarga > 0, "Reload with R")
	g.enemigos.clear()
	g.ronda = 3
	g.completar()
	avanzar(1)
	await foto("mejora", "12-upgrades")
	var id = g.opciones[1]
	tocar("ventaja1")
	comprobar(m.panel == "juego" and g.mejoras[id] == 1, "Activate the second upgrade")
	g.empezar_ola(4)
	g.inmu = 0
	g.herir(999, "INFECTED", Vector2.LEFT)
	avanzar(1)
	await foto("fin", "13-results")
	comprobar(m.perfil.record.partidas == 1 and not m.error_guardado, "Save results at the end of the run")
	tecla(KEY_ENTER)
	comprobar(m.panel == "fin", "Ignore accidental presses on the results screen")
	avanzar(24)
	tocar("inicio")
	comprobar(m.panel == "inicio" and m.g == null, "Return to the main menu")
	tecla(KEY_ESCAPE)
	await foto("cerrar", "14-quit")
	tocar("volver")
	comprobar(m.panel == "inicio", "Cancel quit")
	await escenarios_especiales()
	await finalizar()

func finalizar():
	var ruta = m.perfil.ruta
	m.sfx.detener()
	for i in range(6): await process_frame
	m.free()
	for ext in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(ruta + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ruta + ext))
	print("DISTRICT_ZERO_RESULT ", JSON.stringify({"checks": pruebas, "failures": fallos, "screens": pantallas}))
	quit(0 if fallos.is_empty() else 1)

func escenarios_especiales():
	# Test late waves with the same map geometry.
	var indice := 15
	for ronda in [5, 10, 15, 6, 9, 12]:
		m.g = m.G.new(1900 + ronda, m.mapa)
		var g = m.g
		g.empezar_ola(ronda)
		m.animacion = 0.0
		m.abrir("juego")
		m.opciones()
		m.mundo.actualizar(g, m.ui.size, PASO, 0, false, true)
		if g.jefe:
			g.jefe.p = Vector2(4, -1.5)
			g.jefe.cd = 0
			g.jefe.plan = 0
			comprobar(g.jefe.tipo == 8 + int(ronda / 5) - 1, "Visible boss in wave %d" % ronda)
		else:
			comprobar(g.evento == int(ronda / 3) - 1, "Event in wave %d" % ronda)
		for j in range(4):
			Horda.crear(g, j + 1, Vector2(-4 + 2.2 * j, 4))
		avanzar(18)
		await foto("juego", "%02d-wave-%02d" % [indice, ronda])
		indice += 1
	m.perfil.ajustes.zurdo = true
	m.opciones()
	await dibujar()
	var centro := Vector2.ZERO
	for b in m.entrada.botones:
		if b.accion == "bomba": centro = b.rect.get_center()
	comprobar(centro.x > 0 and centro.x < m.ui.size.x / 2.0, "Grenade button in left-handed mode")
	toque(1, centro, true)
	mover(1, centro + Vector2(86, -26))
	comprobar(m.entrada.apuntando and m.entrada.objetivo.length() > 0, "Drag to aim a grenade")
	await foto("juego", "21-left-handed-grenade")
	toque(1, centro + Vector2(86, -26), false)
	comprobar(not m.entrada.apuntando and m.g.nadas[0] == 1, "Consume the grenade on release")
	tocar("esquiva")
	comprobar(m.g.slide > 0 and m.g.inmu > 0, "Dodge with the mirrored button")
	toque(2, m.entrada.centro_d, true)
	mover(2, m.entrada.centro_d + Vector2(60, 0))
	var cancelado := InputEventScreenTouch.new()
	cancelado.index = 2
	cancelado.canceled = true
	m._input(cancelado)
	comprobar(m.entrada.dedos.is_empty() and not m.entrada.fuego, "Stop firing when a touch is canceled")
	m.perfil.ajustes.zurdo = false
	m.abrir("inicio")
