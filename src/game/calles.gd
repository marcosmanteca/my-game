extends RefCounted


const BORDE = 39.9
const N = 81
const PASOS = [1, -1, N, - N]
var props = []
var solidos: Array[Rect2] = []
var cercanos = []
var libre_celda = PackedByteArray()
var cola = PackedInt32Array()
var ruta = PackedInt32Array()
var objetivo = -1
var distancia = PackedInt32Array()

func _init():
	props = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/map.json"))
	for o in props:
		if o.solid and o.model != "perimeter":
			var tam = Vector2(o.w, o.h)
			solidos.append(Rect2(Vector2(o.x, o.z) - tam * 0.5, tam))

	for y in range(16):
		for x in range(16):
			var zona = Rect2(x * 5 - 42, y * 5 - 42, 9, 9)
			var lista: Array[Rect2] = []
			for r in solidos:
				if zona.intersects(r, true): lista.append(r)
			cercanos.append(lista)
	libre_celda.resize(N * N)
	cola.resize(N * N)
	ruta.resize(N * N)
	distancia.resize(N * N)
	for y in range(1, N - 1):
		for x in range(1, N - 1):
			libre_celda[y * N + x] = int(libre(Vector2(x - 40, y - 40), 0.77))
	actualizar(Vector2.ZERO)

func vecinos(p: Vector2) -> Array:
	return cercanos[clampi(int((p.x + 40) * 0.2), 0, 15) + 16 * clampi(int((p.y + 40) * 0.2), 0, 15)]

func libre(p: Vector2, r: float) -> bool:
	if maxf(absf(p.x), absf(p.y)) + r >= BORDE: return false
	for b: Rect2 in vecinos(p):
		if b.grow(r).has_point(p): return false
	return true

func mover(p: Vector2, delta: Vector2, r: float) -> Vector2:
	var fin = (p + delta).clamp(Vector2.ONE * ( - BORDE + r + 0.001), Vector2.ONE * (BORDE - r - 0.001))
	var zona = vecinos(p)
	for b: Rect2 in zona:
		var margen = b.grow(r)
		if p.y > margen.position.y and p.y < margen.end.y:
			if p.x <= margen.position.x and fin.x > margen.position.x: fin.x = margen.position.x - 0.0002
			elif p.x >= margen.end.x and fin.x < margen.end.x: fin.x = margen.end.x + 0.0002
	for b: Rect2 in zona:
		var margen = b.grow(r)
		if fin.x > margen.position.x and fin.x < margen.end.x:
			if p.y <= margen.position.y and fin.y > margen.position.y: fin.y = margen.position.y - 0.0002
			elif p.y >= margen.end.y and fin.y < margen.end.y: fin.y = margen.end.y + 0.0002
	return fin


func rayar(p: Vector2, dir: Vector2, largo: float, ancho: float = 0.0) -> float:
	var ix = 1.0 / dir.x if absf(dir.x) > 1e-06 else 1000000000.0
	var iy = 1.0 / dir.y if absf(dir.y) > 1e-06 else 1000000000.0
	var t = minf(largo, minf(((BORDE - ancho) if ix > 0 else ( - BORDE + ancho)) - p.x, 1000000000.0) * ix)
	t = minf(t, (((BORDE - ancho) if iy > 0 else ( - BORDE + ancho)) - p.y) * iy)
	for b: Rect2 in solidos:
		var ax = (b.position.x - ancho - p.x) * ix
		var bx = (b.end.x + ancho - p.x) * ix
		if minf(ax, bx) > t or maxf(ax, bx) < 0: continue
		var ay = (b.position.y - ancho - p.y) * iy
		var by = (b.end.y + ancho - p.y) * iy
		var inicio = maxf(minf(ax, bx), minf(ay, by))
		if maxf(0.0, inicio) <= minf(maxf(ax, bx), maxf(ay, by)): t = minf(t, maxf(0.0, inicio))
	return maxf(t, 0.0)

func visible(p: Vector2, q: Vector2, r: float = 0.02) -> bool:
	var v = q - p
	var l = v.length()
	if l < 0.0001: return true
	return rayar(p, v / l, l, r) + 0.001 >= l

func punto(i: int) -> Vector2:
	return Vector2(i % N - 40, i / N - 40)

func celda(p: Vector2) -> int:
	var c = clampi(roundi(p.x) + 40, 0, N - 1) + clampi(roundi(p.y) + 40, 0, N - 1) * N
	if libre_celda[c]: return c
	var best = INF
	var idx = -1
	for y in range(-2, 3):
		for x in range(-2, 3):
			var j = c + y * N + x
			if j < 0 or j >= N * N or !libre_celda[j]: continue
			var d = p.distance_squared_to(punto(j))
			if d < best and d <= 12.51:
				best = d
				idx = j
	return idx

func actualizar(p: Vector2):
	var id = celda(p)
	if id < 0 or id == objetivo: return
	objetivo = id
	ruta.fill(-1)
	distancia.fill(9999)
	cola[0] = id
	ruta[id] = id
	distancia[id] = 0
	var a = 0
	var b = 1
	while a < b:
		var i = cola[a]
		a += 1
		for off: int in PASOS:
			var j = i + off
			if libre_celda[j] and ruta[j] < 0:
				ruta[j] = i
				distancia[j] = distancia[i] + 1
				cola[b] = j
				b += 1

func rumbo(p: Vector2, q: Vector2, r: float) -> Vector2:
	var v = q - p
	var l = v.length()
	if l < 0.02: return Vector2.ZERO
	if rayar(p, v / l, l, r - 0.003) >= l - 0.002: return v / l
	var i = celda(p)
	if i < 0 or ruta[i] < 0: return v / l
	var destino = punto(i)

	for k in range(5):
		if i == objetivo: break
		i = ruta[i]
		var next = punto(i)
		if k > 0 and !visible(p, next, r - 0.005): break
		destino = next
	if destino.distance_squared_to(p) < 0.02: return v / l
	return p.direction_to(destino)

func cerca_libre(p: Vector2, margen: float) -> Vector2:
	if libre(p, margen): return p
	for k in range(1, 21):
		for j in range(16):
			var a = p + Vector2.RIGHT.rotated(j * TAU / 16) * k * 0.5
			if libre(a, margen): return a
	return Vector2.ZERO
