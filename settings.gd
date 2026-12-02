extends Node

signal changed(key)

const SAVES = ["master", "music", "sfx", "voices", "mouse", "shake", "text_speed", "big_text", "instant", "reduce_motion", "reduce_transparency", "easy", "fullscreen", "player_name", "keys"]
const BINDS = ["forward", "left", "back", "right", "squash", "hit", "spin"]

var master = 1.0
var music = 1.0
var sfx = 1.0
var voices = 1.0
var mouse = 1.0
var shake = true
var text_speed = 1.0
var big_text = false
var instant = false
var reduce_motion = false
var reduce_transparency = false
var easy = false
var fullscreen = false
var player_name = ""
var keys = {}
var muffler

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg = ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		for key in SAVES:
			set(key, cfg.get_value("game", key, get(key)))
	apply()
	apply_keys()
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
	save()
	changed.emit(key)

func save():
	var cfg = ConfigFile.new()
	for k in SAVES:
		cfg.set_value("game", k, get(k))
	cfg.save("user://settings.cfg")

func apply():
	vol("Master", master)
	vol("Music", music)
	vol("Sfx", sfx)
	vol("Voices", voices)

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

# keys. only the first key of each action changes, arrows and mouse stay
func bind(action, code):
	var old = first_key(action)
	for a in BINDS:
		var k = first_key(a)
		if a != action and k and k.physical_keycode == code and old:
			keys[a] = old.physical_keycode
	keys[action] = code
	apply_keys()
	save()
	changed.emit("keys")

func reset_keys():
	keys = {}
	apply_keys()
	save()
	changed.emit("keys")

func apply_keys():
	InputMap.load_from_project_settings()
	var mains = {}
	for a in BINDS:
		mains[a] = first_key(a).physical_keycode
	for a in keys:
		var code = keys[a]
		var old = InputMap.action_get_events(a)
		InputMap.action_erase_events(a)
		var e = InputEventKey.new()
		e.physical_keycode = code
		InputMap.action_add_event(a, e)
		for o in old:
			if not (o is InputEventKey and o.physical_keycode in [mains[a], code]):
				InputMap.action_add_event(a, o)
	# one key on two actions fires both, so take it off the other one
	for a in keys:
		for b in BINDS:
			if b == a or keys.get(b) == keys[a]:
				continue
			for e in InputMap.action_get_events(b):
				if e is InputEventKey and e.physical_keycode == keys[a]:
					InputMap.action_erase_event(b, e)

func first_key(action):
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return e
	return null

func key_name(action):
	var e = first_key(action)
	if not e:
		return "?"
	return OS.get_keycode_string(label(e.physical_keycode))

# what goes on the little keycap
func cap(action):
	var e = first_key(action)
	if not e:
		return "?"
	var k = label(e.physical_keycode)
	if k > 32 and k < 97:
		return char(k)
	return OS.get_keycode_string(k).to_upper().left(5)

# azerty people get their own letters. web and headless cant tell so its qwerty there
func label(code):
	if OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		return DisplayServer.keyboard_get_label_from_physical(code)
	return code

# for hints and story lines, "hold (bounce)" etc
func fill(s):
	if not "(" in s:
		return s
	s = s.replace("(bounce)", say("squash")).replace("(hit)", say("hit")).replace("(spin)", say("spin"))
	if "(move)" in s:
		var dirs = [say("forward"), say("left"), say("back"), say("right")]
		var all_short = true
		for d in dirs:
			if d.length() > 1:
				all_short = false
		s = s.replace("(move)", "".join(dirs).to_lower() if all_short else " ".join(dirs))
	return s

func say(action):
	var n = key_name(action)
	return n if n.length() == 1 else n.to_lower()
