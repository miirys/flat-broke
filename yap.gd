extends CanvasLayer

signal cue(name)
signal more
signal chose
signal mashed

const FONT = preload("res://fonts/PixelifySans-Medium.ttf")
const STRIP = preload("res://ui/choice.png")
const PICKED = preload("res://ui/picked.png")
const FACES = {
	"rimmy": preload("res://sprites/face_rimmy.png"),
	"ida": preload("res://sprites/face_ida.png"),
	"pike": preload("res://sprites/face_pike.png"),
	"helmet": preload("res://sprites/face_helmet.png")
}
const MOODS = {
	"rimmy": ["ok", "smug", "scared", "happy", "flat", "shock"],
	"ida": ["ok", "sad", "flat", "happy"],
	"pike": ["ok", "taunt", "sad", "flat"],
	"helmet": ["ok", "hot"]
}

var open = false
var here = []
var held = false
var who = ""
var mouth = 0
var voiced = 0
var blink_at = 3.0
var clock = 0.0
var words
var arrow
var reading = false
var skip = 0.0
var box_pop
var face_hop
var hit
var rows = []
var sel = 0
var left = 0.0
var duration = 0.0
var mashing = false
var mash_count = 0
var note_count = 0

@onready var ui = $Ui
@onready var box = $Ui/Line
@onready var sys = $Ui/System
@onready var portrait = $Ui/Line/Portrait
@onready var face = $Ui/Line/Portrait/Face
@onready var choices = $Ui/Line/Choices
@onready var meter = $Ui/Line/Mash
@onready var settings = get_node_or_null("/root/Set")

func _ready():
	for w in [$Ui/Line/Words, $Ui/System/Words]:
		w.spoke.connect(talk)
		w.slammed.connect(slam)

func say(key):
	if open:
		return
	var txt = FileAccess.get_file_as_string("res://story/%s.txt" % key)
	if FileAccess.get_open_error() != OK:
		push_warning("missing story: " + str(key))
		return
	var lines = []
	var labels = {"end": -1}
	for raw in txt.split("\n"):
		var s = raw.strip_edges()
		if s.is_empty() or s.begins_with("//"):
			continue
		if s.begins_with("#"):
			labels[s.substr(1).strip_edges()] = lines.size()
		else:
			lines.append(s)
	open = true
	ui.show()
	who = ""
	var i = 0
	while i >= 0 and i < lines.size():
		var s = lines[i]
		i += 1
		if s.begins_with("sys:"):
			var note = system_text(s)
			while i < lines.size() and lines[i].begins_with("sys:"):
				note += "\n" + system_text(lines[i])
				i += 1
			who = "sys"
			await read(sys, note)
		elif s.begins_with("@cue "):
			cue.emit(s.substr(5).strip_edges())
			while held or get_tree().paused:
				await get_tree().process_frame
		elif s.begins_with("->"):
			i = labels.get(s.substr(2).strip_edges(), -1)
			await get_tree().process_frame
		elif s.begins_with("?"):
			var opts = [s]
			while i < lines.size() and lines[i].begins_with("?"):
				opts.append(lines[i])
				i += 1
			i = labels.get(await pick(opts), -1)
		elif s.begins_with("mash:"):
			await mash(s.substr(5).strip_edges())
		elif ":" in s:
			var parts = s.split(":", true, 1)
			var bits = parts[0].split(" ", false, 1)
			if bits.size() > 0:
				speaker(bits[0], bits[1].strip_edges() if bits.size() > 1 else "ok")
				await read(box, parts[1].strip_edges())
	for action in ["left", "right", "forward", "back", "squash"]:
		Input.action_release(action)
	ui.hide()
	box.hide()
	sys.hide()
	open = false
	here = []

func system_text(s):
	note_count += 1
	var words_now = s.substr(4).strip_edges()
	var cut = words_now.rfind(" ")
	if note_count % 3 == 2 and cut >= 0 and not "[" in words_now:
		words_now = words_now.substr(0, cut + 1) + "[glitch]" + words_now.substr(cut + 1) + "[/glitch]"
	return words_now

func hold():
	held = true

func go():
	held = false

func still():
	return settings and settings.reduce_motion

func speaker(name, mood):
	who = "rimmy" if name == "marl" else name
	$Ui/Line/Name.text = "you" if who == "helmet" else who
	$Ui/Line/Name.visible = not who.is_empty()
	$Ui/Line/Tab.visible = not who.is_empty()
	var seen = (who in here or name in here or (who == "rimmy" and "marl" in here))
	portrait.visible = FACES.has(who) and not seen
	$Ui/Line/Tab.position.x = 186 if portrait.visible else 24
	$Ui/Line/Name.position.x = 207 if portrait.visible else 45
	box.get_node("Words").position.x = 195 if portrait.visible else 35
	box.get_node("Words").size.x = 843 - box.get_node("Words").position.x
	if not portrait.visible:
		return
	face.texture = FACES[who]
	face.vframes = MOODS[who].size()
	face.frame_coords = Vector2i(0, maxi(0, MOODS[who].find(mood)))
	mouth = 0
	blink_at = clock + randf_range(2.0, 4.5)
	if face_hop:
		face_hop.kill()
	portrait.position.y = 15
	portrait.scale = Vector2.ONE
	if not still():
		portrait.position.y = 6
		portrait.scale = Vector2(0.97, 1.04)
		face_hop = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		face_hop.tween_property(portrait, "position:y", 15.0, 0.22)
		face_hop.tween_property(portrait, "scale", Vector2.ONE, 0.22)

func show_box(panel):
	var entering = not panel.visible
	box.visible = panel == box
	sys.visible = panel == sys
	if not entering:
		return
	if box_pop:
		box_pop.kill()
	box.scale = Vector2.ONE
	sys.scale = Vector2.ONE
	if panel == sys:
		Snd.play("window")
	if not still():
		panel.scale = Vector2(0.97, 0.78)
		box_pop = create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		box_pop.tween_property(panel, "scale", Vector2.ONE, 0.38)

func read(panel, text, wait_last = true):
	show_box(panel)
	words = panel.get_node("Words")
	arrow = panel.get_node("Next")
	words.put(text)
	voiced = 0
	for i in words.pages.size():
		words.show_page(i)
		skip = 0.07
		reading = true
		if not wait_last and i == words.pages.size() - 1:
			return
		await more

func talk(on):
	if not on:
		mouth = 0
		return
	voiced += 1
	mouth = 1 if voiced % 3 != 0 else 0
	if voiced % 2 == 1 and not who.is_empty():
		var voice = who
		if who == "rimmy" and not Snd.bank.has("blip_rimmy"):
			voice = "marl"
		Snd.blip(voice)

func slam():
	if still() or not box.visible:
		return
	if hit:
		hit.kill()
	box.pivot_offset.x = 444
	box.rotation = -0.012
	$Ui/Line/Flash.show()
	$Ui/Line/Flash.modulate.a = 1.0
	hit = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hit.tween_property(box, "rotation", 0.0, 0.16)
	hit.tween_property($Ui/Line/Flash, "modulate:a", 0.0, 0.11)
	hit.tween_callback($Ui/Line/Flash.hide).set_delay(0.14)

func advance():
	if not words.done():
		words.finish()
		return
	arrow.hide()
	reading = false
	mouth = 0
	Snd.play("next")
	more.emit()

func mash(text):
	if who == "sys" or who.is_empty():
		speaker("helmet", "ok")
	await read(box, text, false)
	reading = false
	mashing = true
	mash_count = 0
	meter.get_node("Bar/Fill").size.x = 0
	meter.get_node("Drop").position.x = 147
	meter.show()
	await mashed
	mashing = false
	meter.hide()
	Snd.play("next")

func pump():
	if not words.done():
		words.finish()
		return
	mash_count += 1
	Snd.play("pick")
	meter.get_node("Bar/Fill").size.x = 33 * mash_count
	meter.get_node("Drop").position.x = 147 + 33 * mash_count
	if mash_count >= 10:
		mashed.emit()

func pick(opts):
	if not box.visible:
		speaker("", "ok")
		box.get_node("Words").put("")
		box.get_node("Words").show_page(0)
		show_box(box)
	duration = 0.0
	for i in opts.size():
		var parts = opts[i].substr(1).rsplit(">", true, 1)
		var title = parts[0].strip_edges()
		var jump = parts[-1].strip_edges() if parts.size() > 1 else "end"
		var bang = jump.rfind("!")
		if bang >= 0 and jump.substr(bang + 1).strip_edges().is_valid_float():
			var seconds = jump.substr(bang + 1).strip_edges().to_float()
			if seconds > 0.0:
				duration = seconds if duration <= 0.0 else minf(seconds, duration)
			jump = jump.substr(0, bang).strip_edges()
		var row = NinePatchRect.new()
		row.scale = Vector2(3, 3)
		row.size = Vector2(156, 18)
		row.texture = STRIP
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.position.y = -11 - (opts.size() - i) * 57
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			row.set_patch_margin(side, 8)
		choices.add_child(row)
		var text = Label.new()
		text.text = title.trim_prefix("~").strip_edges()
		text.position = Vector2(19, 0)
		text.size = Vector2(386, 54)
		text.scale = Vector2.ONE / 3.0
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_override("font", FONT)
		text.add_theme_font_size_override("font_size", 24)
		row.add_child(text)
		rows.append({"row": row, "jump": jump, "odd": title.begins_with("~"), "dodged": false, "x": 0.0, "slide": 0.0})
	left = duration
	choices.get_node("Timer").visible = duration > 0.0
	choices.get_node("Timer/Fill").size.x = 471
	choices.get_node("Cursor").show()
	select(0, false)
	var jump = await chose
	for r in rows:
		r.row.hide()
		r.row.queue_free()
	rows.clear()
	choices.get_node("Timer").hide()
	choices.get_node("Cursor").hide()
	return jump

func select(index, sound = true):
	index = wrapi(index, 0, rows.size())
	if sound and index != sel:
		Snd.play("move")
	sel = index
	for i in rows.size():
		rows[i].row.texture = PICKED if i == sel else STRIP
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		dodge(rows[sel])

func dodge(r):
	if not r.odd or r.dodged or still():
		return false
	r.dodged = true
	r.x = 33.0
	r.slide = 33.0
	r.row.position.x = 33
	return true

func choose(index):
	Snd.play("pick")
	chose.emit(rows[index].jump)

func mouse_choice(e):
	var click = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			select(sel + (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if click:
			choose(sel)
		return
	if not click and not e is InputEventMouseMotion:
		return
	for i in rows.size():
		var r = rows[i]
		if not r.row.get_global_rect().has_point(e.position):
			continue
		if dodge(r):
			Snd.play("move")
			return
		select(i)
		if click:
			choose(i)
		return

func _input(e):
	if not open or get_tree().paused:
		return
	var key = 0
	if e is InputEventKey:
		if e.keycode == KEY_ESCAPE or e.physical_keycode == KEY_ESCAPE:
			return
		if e.pressed and not e.echo:
			key = e.keycode if e.keycode != 0 else e.physical_keycode
	get_viewport().set_input_as_handled()
	if held:
		return
	if not rows.is_empty():
		if e is InputEventMouse:
			mouse_choice(e)
		elif key in [KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
			select(sel + (-1 if key in [KEY_UP, KEY_W] else 1))
		elif key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			choose(sel)
		elif key >= KEY_1 and key < KEY_1 + mini(rows.size(), 9):
			choose(key - KEY_1)
		return
	var click = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed
	if mashing and (click or key == KEY_SPACE):
		pump()
	elif reading and (click or key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_CTRL]):
		advance()

func _process(dt):
	if not open or held or get_tree().paused:
		return
	clock += dt
	var fixed = still()
	if words and (reading or mashing or not rows.is_empty()):
		words.tick(dt, settings.text_speed if settings else 1.0, fixed)
		if words.done():
			mouth = 0
		if reading:
			arrow.visible = words.done()
			arrow.frame = 0 if fixed else int(clock * 8.0) % 4
			if Input.is_key_pressed(KEY_CTRL):
				skip -= dt
				if skip <= 0.0:
					advance()
					skip = 0.07
		if mashing:
			meter.get_node("Drop").frame = 0 if fixed else int(clock * 12.0) % 4
	if box.visible and portrait.visible:
		if clock > blink_at + 0.14:
			blink_at = clock + randf_range(2.5, 5.0)
		face.frame_coords.x = 2 if not fixed and clock >= blink_at else mouth
	if sys.visible:
		var flicker = fmod(clock, 3.1)
		sys.get_node("Frame").modulate.a = 0.74 if not fixed and flicker > 2.97 and flicker < 3.04 else 1.0
	if not rows.is_empty():
		for i in rows.size():
			var r = rows[i]
			var x = r.x + (4.0 if i == sel else 0.0)
			var jitter = (int(clock * 24.0) + i) % 3 - 1 if r.odd else 0
			r.slide = lerp(r.slide, x, minf(8 * dt, 1.0))
			r.row.position.x = 0.0 if fixed else roundf(r.slide) + jitter
		var cursor = choices.get_node("Cursor")
		cursor.position = rows[sel].row.position + Vector2(27, 27)
		cursor.frame = 0 if fixed else int(clock * 6.0) % 3
		if duration > 0.0:
			left -= dt
			choices.get_node("Timer/Fill").size.x = 471 * clampf(left / duration, 0.0, 1.0)
			if left <= 0.0:
				choose(rows.size() - 1)
