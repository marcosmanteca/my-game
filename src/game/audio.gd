extends Node

const EFFECT_FILES := {
	"botin": "loot",
	"carga": "reload",
	"clic": "click",
	"escopeta": "shotgun",
	"explosion": "blast",
	"fuego": "flame",
	"fusil": "rifle",
	"golpe": "hit",
	"grito": "scream",
	"grunido": "grunt",
	"paso": "footstep",
	"pistola": "pistol",
	"rugido": "roar",
	"subfusil": "smg",
}

var muestras = {}
var voces: Array[AudioStreamPlayer] = []
var ambiente: AudioStreamPlayer
var volumen = 0.0
var cursor = 0

func _ready():
	for n in ["pistola", "subfusil", "escopeta", "fusil", "carga", "clic", "grunido", "grito", "rugido", "paso", "golpe", "metal", "botin", "explosion", "fuego"]:
		muestras[n] = load("res://assets/audio/" + EFFECT_FILES.get(n, n) + ".wav")
	for i in range(14):
		var player = AudioStreamPlayer.new()
		add_child(player)
		voces.append(player)
	ambiente = AudioStreamPlayer.new()
	ambiente.stream = preload("res://assets/audio/ambience.ogg")
	ambiente.stream.loop = true
	ambiente.volume_db = -18
	add_child(ambiente)
	if DisplayServer.get_name() != "headless": ambiente.play()

func ajustar(n: int):
	volumen = [-80.0, -20.0, -12.0, -6.0, -2.0][n]
	ambiente.volume_db = volumen - 13
	if n == 0:
		for v in voces: v.stop()
		ambiente.stream_paused = true
	else: ambiente.stream_paused = false

func tocar(nombre: String, db: float = 0.0, tono: float = 1.0):
	if volumen < -60 or !muestras.has(nombre) or DisplayServer.get_name() == "headless": return
	for i in range(voces.size()):
		if !voces[cursor].playing: break
		cursor = (cursor + 1) % voces.size()
	var player = voces[cursor]
	player.stream = muestras[nombre]
	player.pitch_scale = tono
	player.volume_db = db + volumen
	player.play()
	cursor = (cursor + 1) % voces.size()

func detener():
	volumen = -80.0
	if is_instance_valid(ambiente):
		ambiente.stop()
		ambiente.stream = null
	for player in voces:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	muestras.clear()

func _exit_tree():
	detener()
