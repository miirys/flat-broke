extends Node

signal changed(key)

const PATH = "user://settings.cfg"
const DEFAULTS = {
	"master": 1.0, "music": 1.0, "sfx": 1.0, "mouse": 1.0, "shake": true,
	"text_speed": 1.0, "reduce_motion": false, "reduce_transparency": false, "fullscreen": false, "player_name": ""
}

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
var filter_tween

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui_settings")
	get_tree().process_frame.connect(settle_shake)
	Snd.child_entered_tree.connect(route_music.call_deferred)
	route_music(null)
	var cfg = ConfigFile.new()
	if cfg.load(PATH) == OK:
		for key in DEFAULTS:
			set(key, clean(key, cfg.get_value("game", key, DEFAULTS[key])))
	apply()
	if not OS.has_feature("web"):
		apply_screen()

func clean(key, value):
	if key == "player_name":
		return value.strip_edges() if typeof(value) == TYPE_STRING else ""
	if typeof(DEFAULTS[key]) == TYPE_BOOL:
		return value if typeof(value) == TYPE_BOOL else DEFAULTS[key]
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)):
		return DEFAULTS[key]
	if key == "mouse" or key == "text_speed":
		return clampf(value, 0.5, 2.0)
	return clampf(value, 0.0, 1.0)

func change(key, value):
	if not DEFAULTS.has(key):
		return
	value = clean(key, value)
	if get(key) == value:
		return
	set(key, value)
	apply()
	if key == "fullscreen":
		apply_screen()
	save()
	changed.emit(key)

func save():
	var cfg = ConfigFile.new()
	for key in DEFAULTS:
		cfg.set_value("game", key, get(key))
	if cfg.save(PATH) != OK:
		push_warning("couldn't save settings")

func apply():
	for pair in [["Master", master], ["Music", music], ["Sfx", sfx]]:
		var bus = AudioServer.get_bus_index(pair[0])
		if bus >= 0:
			AudioServer.set_bus_mute(bus, pair[1] <= 0.0)
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(pair[1], 0.001)))

func apply_screen():
	if DisplayServer.get_name() != "headless":
		var mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
		if get_window().mode != mode:
			get_window().mode = mode

func muffle(on):
	var bus = AudioServer.get_bus_index("Music")
	if bus < 0 or AudioServer.get_bus_effect_count(bus) == 0:
		return
	if filter_tween:
		filter_tween.kill()
	var low = AudioServer.get_bus_effect(bus, 0)
	if not on and not AudioServer.is_bus_effect_enabled(bus, 0):
		return
	AudioServer.set_bus_effect_enabled(bus, 0, true)
	filter_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	filter_tween.tween_property(low, "cutoff_hz", 540.0 if on else 20000.0, 0.22)
	if not on:
		filter_tween.tween_callback(AudioServer.set_bus_effect_enabled.bind(bus, 0, false))

func route_music(_node):
	for p in Snd.voices:
		p.bus = &"Sfx"
	for p in Snd.tunes.values():
		p.bus = &"Music"

func settle_shake():
	if not shake or reduce_motion:
		Fx.shake = 0.0
