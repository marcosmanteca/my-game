extends SceneTree
## Recorrido de la interfaz a paso fijo con toques sobre los botones dibujados.
## Requiere un servidor gráfico. El argumento tras -- es un directorio para PNG.

const PASO = 1.0 / 60.0
const Horda = preload("res://src/game/horda.gd")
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
		comprobar(imagen != null and imagen.save_png(carpeta.path_join(nombre + ".png")) == OK, "Captura " + nombre)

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
		comprobar(m.entrada.pulsado(punto) == accion, "Botón " + accion)
		toque(4, punto, true)
		toque(4, punto, false)
		return
	comprobar(false, "No se encontró el botón " + accion + " en " + m.panel)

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
		printerr("Se necesita una pantalla para las pruebas de interfaz.")
		quit(2)
		return
	var args = OS.get_cmdline_user_args()
	if not args.is_empty():
		carpeta = args[0]
		if DirAccess.make_dir_recursive_absolute(carpeta) != OK:
			printerr("No se pudo crear el directorio de capturas.")
			quit(2)
			return
	m = load("res://main.tscn").instantiate()
	m.perfil.ruta = "user://prueba_ui_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	root.add_child(m)
	# El reloj de la prueba es explícito. Se ignoran eventos reales de ratón y teclado.
	m.set_physics_process(false)
	m.set_process(false)
	m.set_process_input(false)
	m.entrada.ultimo_toque = true
	m.t = 1.25
	m.tiempo_panel = 1.25
	await foto("inicio", "01-inicio")
	comprobar(m.sfx.muestras.size() == 15 and not m.sfx.muestras.values().has(null), "Carga de efectos")
	comprobar(m.sfx.voces.size() == 14 and m.sfx.ambiente.stream.loop, "Voces y bucle de ambiente")
	tocar("opciones")
	await foto("opciones", "02-ajustes")
	tocar("aj_zurdo")
	comprobar(m.entrada.zurdo and m.entrada.centro_i.x > m.entrada.centro_d.x, "Mandos para zurdos")
	tocar("aj_zurdo")
	comprobar(not m.entrada.zurdo and not m.error_guardado, "Restaurar mandos y guardar")
	tocar("volver")
	await dibujar()
	tocar("guia")
	await foto("guia", "03-guia")
	for i in [1, 2, 3]:
		tocar("pag" + str(i))
		await foto("guia", "0%d-guia-%d" % [3 + i, i])
		comprobar(m.pagina == i, "Pestaña de guía %d" % i)
	tecla(KEY_ESCAPE)
	await dibujar()
	tocar("cifras")
	await foto("cifras", "07-records")
	tocar("volver")
	await dibujar()
	tocar("jugar")
	comprobar(m.panel == "carga", "Se muestra la carga")
	for i in range(3): await process_frame
	comprobar(m.panel == "juego" and m.g != null and m.mundo.visible, "Inicio real de partida")
	if m.g == null:
		await finalizar()
		return
	# La carga real usa azar. Sustituimos el estado de prueba por uno reproducible.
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
	comprobar(g.pos.x > 1.0 and g.tiros[1] > 0 and m.entrada.fuego, "Movimiento y disparo simultáneos")
	await foto("juego", "08-combate")
	toque(1, izq, false)
	toque(2, der, false)
	comprobar(not m.entrada.fuego and m.entrada.movimiento == Vector2.ZERO, "Soltar ambos mandos")
	tocar("pausa")
	await dibujar()
	tocar("mapa")
	await dibujar()
	tocar("marcar")
	comprobar(g.baliza != null, "Colocar marca en el mapa")
	await foto("mapa", "09-mapa")
	tocar("borrar_senal")
	comprobar(g.baliza == null, "Quitar marca")
	tocar("reanudar")
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var reloj = g.tiempo
	avanzar(10)
	comprobar(not m.activo and m.sfx.ambiente.stream_paused and reloj == g.tiempo, "Pausa por pérdida de foco")
	m._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	comprobar(m.activo and not m.sfx.ambiente.stream_paused, "Recuperación del foco y sonido")
	await foto("pausa", "10-pausa")
	tocar("confirmar")
	await foto("confirmar", "11-confirmar")
	tocar("volver")
	tecla(KEY_ENTER)
	comprobar(m.panel == "juego", "Continuar con Intro")
	tecla(KEY_R)
	comprobar(g.recarga > 0, "Recargar con R")
	g.enemigos.clear()
	g.ronda = 3
	g.completar()
	avanzar(1)
	await foto("mejora", "12-mejoras")
	var id = g.opciones[1]
	tocar("ventaja1")
	comprobar(m.panel == "juego" and g.mejoras[id] == 1, "Activar la segunda mejora")
	g.empezar_ola(4)
	g.inmu = 0
	g.herir(999, "INFECTADO", Vector2.LEFT)
	avanzar(1)
	await foto("fin", "13-fin")
	comprobar(m.perfil.record.partidas == 1 and not m.error_guardado, "Registro al finalizar")
	tecla(KEY_ENTER)
	comprobar(m.panel == "fin", "Protección ante pulsaciones accidentales")
	avanzar(24)
	tocar("inicio")
	comprobar(m.panel == "inicio" and m.g == null, "Vuelta al menú")
	tecla(KEY_ESCAPE)
	await foto("cerrar", "14-salir")
	tocar("volver")
	comprobar(m.panel == "inicio", "Cancelar salida")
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
	print("DISTRITO_RESULTADO ", JSON.stringify({"pruebas": pruebas, "fallos": fallos, "pantallas": pantallas}))
	quit(0 if fallos.is_empty() else 1)

func escenarios_especiales():
	# Partidas de prueba de oleadas tardías. Todas comparten la misma geometría.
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
			comprobar(g.jefe.tipo == 8 + int(ronda / 5) - 1, "Jefe visible de la ola %d" % ronda)
		else:
			comprobar(g.evento == int(ronda / 3) - 1, "Evento de la ola %d" % ronda)
		for j in range(4):
			Horda.crear(g, j + 1, Vector2(-4 + 2.2 * j, 4))
		avanzar(18)
		await foto("juego", "%02d-oleada-%02d" % [indice, ronda])
		indice += 1
	m.perfil.ajustes.zurdo = true
	m.opciones()
	await dibujar()
	var centro := Vector2.ZERO
	for b in m.entrada.botones:
		if b.accion == "bomba": centro = b.rect.get_center()
	comprobar(centro.x > 0 and centro.x < m.ui.size.x / 2.0, "Granada en el lado zurdo")
	toque(1, centro, true)
	mover(1, centro + Vector2(86, -26))
	comprobar(m.entrada.apuntando and m.entrada.objetivo.length() > 0, "Arrastre al apuntar una granada")
	await foto("juego", "21-granada-zurdo")
	toque(1, centro + Vector2(86, -26), false)
	comprobar(not m.entrada.apuntando and m.g.nadas[0] == 1, "Consumo al soltar una granada")
	tocar("esquiva")
	comprobar(m.g.slide > 0 and m.g.inmu > 0, "Esquiva desde el botón invertido")
	toque(2, m.entrada.centro_d, true)
	mover(2, m.entrada.centro_d + Vector2(60, 0))
	var cancelado := InputEventScreenTouch.new()
	cancelado.index = 2
	cancelado.canceled = true
	m._input(cancelado)
	comprobar(m.entrada.dedos.is_empty() and not m.entrada.fuego, "Desactivar disparo al cancelar un toque")
	m.perfil.ajustes.zurdo = false
	m.abrir("inicio")
