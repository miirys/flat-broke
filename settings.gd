extends Node

signal changed(key)

const SAVES = ["master", "music", "sfx", "mouse", "shake", "text_speed", "reduce_motion", "reduce_transparency", "fullscreen", "player_name"]

var master = 1.0
var music = 1.0
var sfx = 1.0
var mouse = 1.0
var shake = true
var text_speed = 1.0
var reduce_motion = false
var reduce_transparency = false
var fullscreen = false
var player_name = ""
var muffler

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg = ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		for key in SAVES:
			set(key, cfg.get_value("game", key, get(key)))
	apply()
	if not OS.has_feature("web"):
		apply_screen()

func change(key, value):
	if key == "player_name":
		value = value.strip_edges()
	if get(key) == value:
		return
	set(key, value)
	apply()
	if key == "fullscreen":
		apply_screen()
	if not shake or reduce_motion:
		Fx.shake = 0.0
	var cfg = ConfigFile.new()
	for k in SAVES:
		cfg.set_value("game", k, get(k))
	cfg.save("user://settings.cfg")
	changed.emit(key)

func apply():
	vol("Master", master)
	vol("Music", music)
	vol("Sfx", sfx)

func vol(bus_name, v):
	var bus = AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_mute(bus, v <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.001)))

func apply_screen():
	if DisplayServer.get_name() == "headless":
		return
	var mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	if get_window().mode != mode:
		get_window().mode = mode

func muffle(on):
	var bus = AudioServer.get_bus_index("Music")
	if muffler:
		muffler.kill()
	if not on and not AudioServer.is_bus_effect_enabled(bus, 0):
		return
	AudioServer.set_bus_effect_enabled(bus, 0, true)
	muffler = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	muffler.tween_property(AudioServer.get_bus_effect(bus, 0), "cutoff_hz", 540.0 if on else 20000.0, 0.22)
	if not on:
		muffler.tween_callback(AudioServer.set_bus_effect_enabled.bind(bus, 0, false))
