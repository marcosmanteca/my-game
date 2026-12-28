extends Node
const G = preload("res://src/game/partida.gd")
const C = preload("res://src/game/catalogo.gd")
const Escena = preload("res://src/city/escena.gd")
const Interfaz = preload("res://src/ui/interfaz.gd")
const Perfil = preload("res://src/game/perfil.gd")
const Sonido = preload("res://src/game/sonido.gd")
const Mandos = preload("res://src/ui/mandos.gd")
var g
var mapa
var ui
var mundo
var entrada = Mandos.new()
var perfil = Perfil.new()
var sfx
var panel = "inicio"
var previo = "inicio"
var volver_a = "inicio"
var pagina = 0
var nuevo = false
var t = 0.0
var tiempo_panel = 0.0
var error_guardado = false
var retardo = 0.0
var animacion = 0.0
var activo = true
var cerrando = false

func _ready():
	Engine.max_fps = 30
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	perfil.cargar()
	sfx = Sonido.new()
	add_child(sfx)
	mundo = Escena.new()
	mundo.visible = false
	add_child(mundo)
	var lienzo = CanvasLayer.new()
	add_child(lienzo)
	ui = Interfaz.new()
	ui.m = self
	lienzo.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(disposicion)
	disposicion()
	opciones()

func disposicion():
	if !is_instance_valid(ui): return
	entrada.soltar()
	var margen = Vector2.ZERO
	if OS.get_name() == "Android":
		var fisico = Vector2(DisplayServer.window_get_size())
		var segura = Rect2(DisplayServer.get_display_safe_area())
		if segura.size.x > 0 and fisico.x > 0:
			margen = Vector2(maxf(segura.position.x, fisico.x - segura.end.x), maxf(segura.position.y, fisico.y - segura.end.y)) * ui.size / fisico
			margen = margen.clamp(Vector2.ZERO, Vector2(100, 50))
	entrada.geometria(ui.size, perfil.ajustes, margen)

func opciones():
	sfx.ajustar(perfil.ajustes.volumen)
	mundo.configurar(perfil.ajustes.calidad)
	mundo.sangre = perfil.ajustes.sangre
	if g != null: g.ayuda = perfil.ajustes.asistencia
	disposicion()

func abrir(nombre: String):
	previo = panel
	panel = nombre
	tiempo_panel = 0
	entrada.soltar()
	entrada.botones.clear()
	Engine.max_fps = 60 if panel == "juego" else 30
	mundo.visible = g != null and panel in ["juego", "pausa", "mejora", "fin", "salir", "confirmar"]
	if panel == "inicio": g = null
	if panel in ["opciones", "guia", "cifras", "mapa"]:
		pagina = 0
		volver_a = previo
	ui.queue_redraw()

func iniciar():
	abrir("carga")

	await get_tree().process_frame
	await get_tree().process_frame
	if panel != "carga": return
	g = G.new(0, mapa)
	mapa = g.barrio
	g.sonido.connect(sfx.tocar)
	g.vibrar.connect(_vibrar)
	nuevo = false
	animacion = 0
	mundo.preparar(mapa)
	opciones()
	mundo.actualizar(g, ui.size, 0.016, 0, perfil.ajustes.temblor, true)
	abrir("juego" if activo else "pausa")
	if perfil.record.partidas == 0:
		g.informar("IZQUIERDA  •  DISPARAR      DERECHA  •  MOVER" if entrada.zurdo else "IZQUIERDA  •  MOVER      DERECHA  •  DISPARAR", 5)

func _vibrar(ms: int):
	if perfil.ajustes.vibracion and OS.get_name() == "Android": Input.vibrate_handheld(ms)

func guardar():
	error_guardado = !perfil.guardar()

func terminar(abandono: bool):
	if g == null or panel == "fin": return
	g.fase = "fin"
	nuevo = perfil.registrar(g)
	guardar()
	if abandono: abrir("inicio")
	else:
		abrir("fin")
		retardo = 0.36

func _physics_process(dt):
	if panel != "juego" or !activo or g == null: return
	entrada.procesar(g, mundo, dt)
	animacion += dt
	if g.fase == "fin": terminar(false)
	elif g.fase == "mejora": abrir("mejora")

func _process(dt):
	t += dt
	tiempo_panel += dt
	retardo = maxf(0, retardo - dt)
	if panel == "juego" and g != null:
		mundo.actualizar(g, ui.size, dt, animacion, perfil.ajustes.temblor)
	ui.queue_redraw()

func _notification(what):
	if !is_node_ready() or cerrando: return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		activo = false
		entrada.soltar()
		if panel == "juego": abrir("pausa")
		if is_instance_valid(sfx): sfx.ambiente.stream_paused = true
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		activo = true
		if is_instance_valid(sfx): sfx.ambiente.stream_paused = perfil.ajustes.volumen == 0
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST: atras()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST: cerrar_app()

func cerrar_app():
	if cerrando: return
	cerrando = true
	guardar()
	activo = false
	entrada.soltar()
	sfx.detener()

	for i in range(4): await get_tree().process_frame
	get_tree().quit()

func _input(e):
	if !is_node_ready() or retardo > 0 or cerrando: return
	if e is InputEventScreenTouch:
		if e.canceled: entrada.soltar()
		else: entrada.tocado(e.index, e.position, e.pressed, self)
	elif e is InputEventScreenDrag:
		entrada.arrastrado(e.index, e.position, self)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.button_index == MOUSE_BUTTON_LEFT: entrada.tocado(-1, e.position, e.pressed, self)
		elif e.pressed and panel == "juego":
			if e.button_index == MOUSE_BUTTON_RIGHT: accion("bomba")
			elif e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: accion("cambio")
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		entrada.arrastrado(-1, e.position, self)
	elif e is InputEventKey and e.pressed and !e.echo:
		if e.keycode == KEY_ESCAPE: atras()
		elif e.keycode == KEY_ENTER:
			if panel in ["inicio", "fin"]: accion("jugar")
			elif panel == "pausa": accion("reanudar")
		elif panel == "juego":
			match e.keycode:
				KEY_R: accion("recarga")
				KEY_SPACE, KEY_SHIFT: accion("esquiva")
				KEY_Q, KEY_TAB: accion("cambio")
				KEY_1, KEY_2, KEY_3: g.cambiar_a(e.keycode - KEY_1)
				KEY_E: accion("recoge")
				KEY_G: accion("bomba")
				KEY_F: accion("tipo")
				KEY_P: accion("pausa")
				KEY_M: accion("mapa")
		elif panel == "mejora" and e.keycode in [KEY_1, KEY_2, KEY_3]: accion("ventaja" + str(e.keycode - KEY_1))

func atras():
	match panel:
		"inicio": abrir("cerrar")
		"cerrar", "fin": abrir("inicio")
		"juego": abrir("pausa")
		"pausa": abrir("juego")
		"confirmar": abrir("pausa")
		"opciones", "guia", "cifras", "mapa": abrir(volver_a)

func accion(id: String):
	if retardo > 0: return
	if panel == "juego":
		match id:
			"pausa": abrir("pausa")
			"mapa": abrir("mapa")
			"recarga": g.recargar()
			"cambio": g.cambiar()
			"esquiva": g.esquivar(entrada.andar())
			"recoge": g.recoger_arma()
			"tipo": g.cambiar_bomba()
			"bomba":
				g.lanzar(mundo.desde_pantalla(entrada.raton) if entrada.mouse_activo else g.pos + g.mira * 6)
		return
	sfx.tocar("clic", -10, 1.3)
	match id:
		"jugar": iniciar()
		"reanudar": abrir("juego")
		"opciones", "guia", "cifras", "inicio", "confirmar", "mapa": abrir(id)
		"borrar_senal": g.baliza = null
		"volver": atras()
		"retirarse": terminar(true)
		"cerrar": cerrar_app()
		_:
			if id.begins_with("ventaja") and panel == "mejora":
				g.elegir(int(id.right(1)))
				abrir("juego")
			elif id.begins_with("pag"): pagina = int(id.right(1))
			elif id.begins_with("aj_"):
				var k = id.trim_prefix("aj_")
				var a = perfil.ajustes
				if a[k] is bool: a[k] = !a[k]
				else: a[k] = (a[k] + 1) % (5 if k == "volumen" else 3)
				opciones()
				guardar()
