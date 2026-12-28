extends Resource


const ARMAS = [

	["Pistola", 12, 0, 20, 0.28, 1.1, 13.0, 0.042, 1, 0.055, "pistola", 1.0],
	["Subfusil", 30, 1, 27, 0.088, 1.45, 12.5, 0.065, 1, 0.044, "subfusil", 1.1],
	["Escopeta", 8, 2, 23, 0.72, 2.1, 8.0, 0.245, 9, 0.18, "escopeta", 0.86],
	["Fusil de asalto", 30, 3, 44, 0.118, 1.75, 16.0, 0.037, 1, 0.079, "fusil", 1.13],
	["Ametralladora", 100, 3, 39, 0.081, 3.8, 15.0, 0.079, 1, 0.074, "fusil", 0.87],
	["Rifle de precisión", 5, 4, 225, 0.84, 2.2, 24.0, 0.008, 1, 0.21, "escopeta", 0.67],
	["Lanzallamas", 100, 5, 14, 0.07, 2.75, 5.8, 0.32, 1, 0.022, "fuego", 1.0],
	["Lanzagranadas", 6, 6, 205, 0.7, 2.9, 13.0, 0.015, 1, 0.15, "subfusil", 0.53]
]
const MUNICION = ["Reserva ilimitada", "9 mm", "Cartuchos", "5,56 mm", "7,62 mm", "Combustible", "40 mm"]
const CAJA = [0, 60, 12, 75, 12, 100, 6]
const TOPE = [0, 300, 64, 450, 60, 500, 36]
const ARROJABLE = ["Granada", "Molotov", "Mina"]
const ENEMIGOS = [

	["Caminante", 50, 1.52, 10, 20, 0.35, 1.0, "b4ca8b"],
	["Corredor", 35, 3.85, 8, 40, 0.32, 0.98, "ff896d"],
	["Blindado", 180, 1.38, 20, 80, 0.44, 1.23, "82caff"],
	["Explosivo", 70, 2.04, 30, 60, 0.41, 1.18, "ff7234"],
	["Escupidor", 80, 1.6, 9, 70, 0.37, 1.08, "b6ef43"],
	["Arrastrador", 40, 2.75, 9, 50, 0.3, 0.8, "ebdbb9"],
	["Bruto", 350, 1.68, 25, 150, 0.56, 1.49, "ffae6c"],
	["Gritón", 90, 1.92, 12, 100, 0.37, 1.05, "d18ff6"],
	["El Demoledor", 1800, 1.7, 30, 500, 0.72, 2.02, "ff703d"],
	["La Matriarca", 2250, 1.65, 26, 500, 0.68, 1.91, "c9f35f"],
	["El Mutante", 2700, 2.52, 25, 500, 0.62, 1.75, "ff6081"]
]
const RASGOS = [
	"Avanza en grupo. Evita las esquinas.",
	"Corre hacia ti. Dispara antes de que te rodee.",
	"El peto desvía el daño frontal. Rodéalo.",
	"Se hincha y estalla. Usa la explosión contra la horda.",
	"Escupe ácido. Sal del círculo verde.",
	"Ataca a ras del suelo. Vigila tus flancos.",
	"Te embiste en línea recta. Esquiva hacia un lado.",
	"Atrae corredores con sus alaridos. Dale prioridad.",
	"Embiste y golpea el suelo. Evita sus marcas naranjas.",
	"Genera crías y escupe ácido en abanico.",
	"Alterna saltos y embestidas. Corre tras su aterrizaje."
]
const OLEADAS = [
	[100, 0, 0, 0, 0, 0, 0, 0], [76, 24, 0, 0, 0, 0, 0, 0],
	[63, 25, 0, 12, 0, 0, 0, 0], [56, 22, 0, 12, 10, 0, 0, 0],
	[55, 25, 0, 10, 10, 0, 0, 0], [46, 22, 12, 10, 10, 0, 0, 0],
	[38, 20, 11, 10, 10, 11, 0, 0], [36, 19, 10, 9, 9, 11, 6, 0],
	[30, 22, 11, 10, 10, 10, 7, 0], [34, 20, 11, 9, 9, 11, 6, 0],
	[24, 21, 12, 10, 10, 9, 9, 5], [18, 23, 14, 10, 10, 9, 10, 6]
]
const EVENTOS = ["", "Apagón", "Niebla", "Estampida"]
const MEJORAS = [
	["Manos rápidas", "Recarga un 25 % más rápido."],
	["Munición letal", "Inflige un 15 % más de daño."],
	["Atleta", "Aumenta tu velocidad un 10 %."],
	["Superviviente", "Gana 25 de vida máxima y recupera 25."],
	["Ingeniería", "Amplía un 20 % el radio de tus explosiones."],
	["Adrenalina", "Reduce un 20 % la espera entre esquivas."],
	["Carroñero", "Encuentra un 30 % más de munición."]
]
const N_BOTIN = ["Arma", "Munición", "Botiquín", "Vendas", "Chaleco", "Explosivo", "Perforante", "Incendiaria", "Suministros"]
const TOPE_ACTIVOS = 48
const DURACION = 40.0
const DESCANSO = 8.0
const ALTO = 15.8

static func cupo(ronda: int) -> int:
	return mini(100, 24 + 6 * (ronda - 1))

static func segundos(t: float) -> int:

	return floori(t + 1e-06)

static func reloj(t: float) -> String:
	var s = segundos(t)
	return "%02d:%02d" % [s / 60, s % 60]

static func miles(n: int) -> String:
	var s = str(n)
	var result = ""
	while s.length() > 3:
		result = "." + s.right(3) + result
		s = s.left(-3)
	return s + result

static func vacio(n: int) -> Array:
	var a = []
	a.resize(n)
	a.fill(0)
	return a

static func botin_nombre(item: Dictionary) -> String:
	match int(item.tipo):
		0: return ARMAS[item.id][0]
		1: return "Caja surtida" if item.id == 0 else MUNICION[item.id]
		5: return ARROJABLE[item.id]
		6, 7: return "Munición " + N_BOTIN[item.tipo].to_lower()
	return N_BOTIN[item.tipo]
