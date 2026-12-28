extends Resource


const ARMAS = [

	["Pistol", 12, 0, 20, 0.28, 1.1, 13.0, 0.042, 1, 0.055, "pistola", 1.0],
	["SMG", 30, 1, 27, 0.088, 1.45, 12.5, 0.065, 1, 0.044, "subfusil", 1.1],
	["Shotgun", 8, 2, 23, 0.72, 2.1, 8.0, 0.245, 9, 0.18, "escopeta", 0.86],
	["Assault rifle", 30, 3, 44, 0.118, 1.75, 16.0, 0.037, 1, 0.079, "fusil", 1.13],
	["Machine gun", 100, 3, 39, 0.081, 3.8, 15.0, 0.079, 1, 0.074, "fusil", 0.87],
	["Sniper rifle", 5, 4, 225, 0.84, 2.2, 24.0, 0.008, 1, 0.21, "escopeta", 0.67],
	["Flamethrower", 100, 5, 14, 0.07, 2.75, 5.8, 0.32, 1, 0.022, "fuego", 1.0],
	["Grenade launcher", 6, 6, 205, 0.7, 2.9, 13.0, 0.015, 1, 0.15, "subfusil", 0.53]
]
const MUNICION = ["Unlimited reserve", "9 mm", "Shells", "5.56 mm", "7.62 mm", "Fuel", "40 mm"]
const CAJA = [0, 60, 12, 75, 12, 100, 6]
const TOPE = [0, 300, 64, 450, 60, 500, 36]
const ARROJABLE = ["Grenade", "Molotov", "Mine"]
const ENEMIGOS = [

	["Walker", 50, 1.52, 10, 20, 0.35, 1.0, "b4ca8b"],
	["Runner", 35, 3.85, 8, 40, 0.32, 0.98, "ff896d"],
	["Armored", 180, 1.38, 20, 80, 0.44, 1.23, "82caff"],
	["Bomber", 70, 2.04, 30, 60, 0.41, 1.18, "ff7234"],
	["Spitter", 80, 1.6, 9, 70, 0.37, 1.08, "b6ef43"],
	["Crawler", 40, 2.75, 9, 50, 0.3, 0.8, "ebdbb9"],
	["Brute", 350, 1.68, 25, 150, 0.56, 1.49, "ffae6c"],
	["Screamer", 90, 1.92, 12, 100, 0.37, 1.05, "d18ff6"],
	["The Demolisher", 1800, 1.7, 30, 500, 0.72, 2.02, "ff703d"],
	["The Matriarch", 2250, 1.65, 26, 500, 0.68, 1.91, "c9f35f"],
	["The Mutant", 2700, 2.52, 25, 500, 0.62, 1.75, "ff6081"]
]
const RASGOS = [
	"Moves in groups. Stay clear of corners.",
	"Rushes you. Shoot before you are surrounded.",
	"Armor blocks frontal damage. Flank it.",
	"Swells and explodes. Use the blast against the horde.",
	"Spits acid. Stay out of the green circle.",
	"Attacks low to the ground. Watch your flanks.",
	"Charges straight at you. Dodge sideways.",
	"Its screams attract runners. Target it first.",
	"Charges and slams the ground. Avoid its orange markers.",
	"Spawns hatchlings and spits acid in a spread.",
	"Alternates leaps and charges. Move after it lands."
]
const OLEADAS = [
	[100, 0, 0, 0, 0, 0, 0, 0], [76, 24, 0, 0, 0, 0, 0, 0],
	[63, 25, 0, 12, 0, 0, 0, 0], [56, 22, 0, 12, 10, 0, 0, 0],
	[55, 25, 0, 10, 10, 0, 0, 0], [46, 22, 12, 10, 10, 0, 0, 0],
	[38, 20, 11, 10, 10, 11, 0, 0], [36, 19, 10, 9, 9, 11, 6, 0],
	[30, 22, 11, 10, 10, 10, 7, 0], [34, 20, 11, 9, 9, 11, 6, 0],
	[24, 21, 12, 10, 10, 9, 9, 5], [18, 23, 14, 10, 10, 9, 10, 6]
]
const EVENTOS = ["", "Blackout", "Fog", "Stampede"]
const MEJORAS = [
	["Quick Hands", "Reload 25% faster."],
	["Lethal Rounds", "Deal 15% more damage."],
	["Athlete", "Move 10% faster."],
	["Survivor", "Gain 25 maximum health and heal 25."],
	["Engineering", "Increase blast radius by 20%."],
	["Adrenaline", "Reduce dodge cooldown by 20%."],
	["Scavenger", "Find 30% more ammo."]
]
const N_BOTIN = ["Weapon", "Ammo", "Medkit", "Bandages", "Body armor", "Bomber", "Armor-piercing", "Incendiary", "Supplies"]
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
		result = "," + s.right(3) + result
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
		1: return "Mixed ammo box" if item.id == 0 else MUNICION[item.id]
		5: return ARROJABLE[item.id]
		6, 7: return N_BOTIN[item.tipo] + " ammo"
	return N_BOTIN[item.tipo]
