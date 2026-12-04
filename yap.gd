extends CanvasLayer

signal cue(name)
signal more
signal chose
signal named

const CHOICE = preload("res://ui/choice.tscn")
# auto lines (the ending) stay up this long, plus a bit per letter
const AUTO_HOLD = 1.4
const AUTO_PER_CHAR = 0.085
const FACES = {
	"rimmy": preload("res://sprites/face_rimmy.png"),
	"ida": preload("res://sprites/face_ida.png"),
	"pike": preload("res://sprites/face_pike.png"),
	"helmet": preload("res://sprites/face_helmet.png"),
	"hanne": preload("res://sprites/face_hanne.png"),
	"auditor": preload("res://sprites/face_auditor.png")
}
const MOODS = {
	"rimmy": ["ok", "smug", "scared", "happy", "flat", "shock"],
	"ida": ["ok", "sad", "flat", "happy"],
	"pike": ["ok", "taunt", "sad", "flat"],
	"helmet": ["ok", "hot", "ouch", "sad", "happy"],
	"hanne": ["ok", "smug", "happy", "sad", "mad", "shock", "huh", "tsun", "shy"],
	"auditor": ["ok", "flat", "mad"]
}

var open = false
var here = []
var met = []
var held = false
var free = false
var who = ""
var last_mood = ""
var mouth = 0
var voiced = 0
var blink_at = 3.0
var clock = 0.0
var reading = false
var ready_at = -1.0
var tap_at = -1.0
var rows = []
var sel = 0
var run = 0
var naming = false
var mouse_mode = Input.MOUSE_MODE_VISIBLE
var hint_t = 0.0
var hint_room
var skipping = false
var card_t = 0.0
var old_mouse = Input.MOUSE_MODE_VISIBLE
var auto = false
var auto_at = 0.0

@onready var ui = $Ui
@onready var box = $Ui/Line
@onready var portrait = $Ui/Line/Portrait
@onready var face = $Ui/Line/Portrait/Face
@onready var words = $Ui/Line/Words
@onready var next = $Ui/Line/Next
@onready var choices = $Ui/Line/Choices
@onready var name_box = $Ui/Line/NameBox
@onready var field = $Ui/Line/NameBox/Pad/Row/Field
@onready var hint = $Ui/Hint
@onready var hint_text = $Ui/Hint/Text
@onready var cards = $Ui/Cards
@onready var card_text = $Ui/Cards/Text

func _ready():
	words.spoke.connect(talk)
	words.accent.connect(accent)
	card_text.spoke.connect(card_beep)

func stop():
	run += 1
	go()
	auto = false
	open = false
	here = []
	reading = false
	who = ""
	ui.hide()
	box.hide()
	next.hide()
	clear_hint()
	if cards.visible:
		end_cards()
	if naming:
		close_name()
		named.emit()
	more.emit()
	chose.emit("end")

# by_itself: no skipping. @at waits on the song
func say(key, by_itself = false):
	if open:
		return
	var txt = FileAccess.get_file_as_string("res://story/%s.txt" % key)
	if FileAccess.get_open_error() != OK:
		push_warning("missing story: " + str(key))
		return
	run += 1
	var me = run
	var lines = []
	var labels = {"end": -1}
	for raw in txt.split("\n"):
		var s = raw.trim_suffix("\r")
		if s.is_empty() or s.begins_with("//"):
			continue
		if s.begins_with("#"):
			labels[s.substr(1).strip_edges()] = lines.size()
		else:
			lines.append(s)
	open = true
	auto = by_itself
	ui.show()
	hint.hide()
	who = ""
	var i = 0
	while me == run and i >= 0 and i < lines.size():
		var s = lines[i]
		i += 1
		if cards.visible and not s.begins_with("card: "):
			end_cards()
		if s.begins_with("card: "):
			if not skipping:
				await card(s.substr(6))
		elif s.begins_with("@cue "):
			cue.emit(s.substr(5).strip_edges())
			if held:
				box.hide()
			while me == run and (held or get_tree().paused):
				await get_tree().process_frame
		elif s.begins_with("@at "):
			var song = Snd.tunes.get(Snd.now)
			while me == run and song and song.playing and song.get_playback_position() < float(s.substr(4)):
				await get_tree().process_frame
		elif s == "@name":
			await ask_name()
		elif s.begins_with("->"):
			i = labels.get(s.substr(2).strip_edges(), -1)
		elif s.begins_with("? "):
			var opts = [s]
			while i < lines.size() and lines[i].begins_with("? "):
				opts.append(lines[i])
				i += 1
			i = labels.get(await pick(opts), -1)
		elif s.begins_with("hint: "):
			show_hint(s.substr(6))
		elif s.begins_with("hint top: "):
			show_hint(s.substr(10), true)
		elif s.begins_with("think: "):
			speaker("", "ok")
			await read(s.substr(7))
		elif ": " in s:
			var parts = s.split(": ", true, 1)
			var bits = parts[0].split(" ", false, 1)
			speaker(bits[0], bits[1] if bits.size() > 1 else "ok")
			await read(parts[1])
			if me != run:
				break
			for n in FACES:
				if n not in met and RegEx.create_from_string("\\b" + n).search(parts[1].to_lower()):
					met.append(n)
	if me != run:
		return
	for action in ["left", "right", "forward", "back", "squash"]:
		Input.action_release(action)
	box.hide()
	open = false
	auto = false
	here = []
	ui.visible = hint_t > 0.0

func card(line):
	var me = run
	if not cards.visible:
		skipping = false
		cards.show()
		card_text.hide()
		$Ui/Cards/Skip.visible = true
		$Ui/Cards/Skip.modulate.a = 0.6
		var room = get_tree().get_first_node_in_group("room")
		if room:
			room.game.hud.menu.playing = false
		old_mouse = Input.mouse_mode
		unlock_mouse()
		$Cards.play("black")
		await get_tree().create_timer(0.8).timeout
		if me != run or skipping:
			return
	card_text.put(line)
	var w = 0.0
	for g in card_text.pages[0]:
		w = maxf(w, g.at.x + g.w)
	card_text.position.x = roundf((cards.size.x - w) / 2)
	card_text.modulate.a = 1.0
	card_text.show()
	card_text.show_page(0)
	if Set.instant:
		card_text.finish()
	card_t = 1.4 + line.length() * 0.02
	reading = true
	await more
	reading = false
	if me != run or skipping:
		return
	$Cards.play("fade")
	await get_tree().create_timer(0.85).timeout

func card_beep(on):
	voiced += 1
	if on and voiced % 2 == 1:
		Snd.blip("sys")

func end_cards():
	cards.hide()
	skipping = false
	reading = false
	$Cards.stop()
	var room = get_tree().get_first_node_in_group("room")
	if room:
		room.game.hud.menu.playing = room.game.playing
		if old_mouse == Input.MOUSE_MODE_CAPTURED:
			room.game.hud.menu.capture()
	var f = FileAccess.open("user://seen_intro", FileAccess.WRITE)
	if f:
		f.store_string("yes")

func player():
	var n = clean_name(Set.player_name)
	return n if not n.is_empty() else "you"

func ask_name():
	naming = true
	mouse_mode = Input.mouse_mode
	field.text = clean_name(Set.player_name)
	name_box.show()
	unlock_mouse()
	field.grab_focus()
	field.select_all()
	await named

func unlock_mouse():
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	var room = get_tree().get_first_node_in_group("room")
	if room:
		room.game.hud.menu.had = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func clean_name(text):
	var clean = ""
	for c in text:
		if c.unicode_at(0) >= 32 and words.FONT.has_char(c.unicode_at(0)):
			clean += c
	return " ".join(clean.split(" ", false)).left(12).strip_edges()

func save_name(_text = ""):
	Set.change("player_name", clean_name(field.text))
	close_name()
	named.emit()

func close_name():
	naming = false
	field.release_focus()
	name_box.hide()
	if not get_tree().paused:
		Input.mouse_mode = mouse_mode

func show_hint(line, top = false):
	hint_room = get_tree().get_first_node_in_group("room")
	hint.anchor_top = 0.0 if top else 1.0
	hint.anchor_bottom = hint.anchor_top
	hint.offset_top = 125.0 if top else -158.0
	hint_text.text = Set.fill(line).replace("(name)", player())
	hint.offset_bottom = hint.offset_top + hint_text.get_minimum_size().y + 32.0
	hint_t = 8.0

func clear_hint():
	hint_t = 0.0
	hint.hide()
	if not open:
		ui.hide()

func tick_hint(dt):
	if hint_t <= 0.0:
		return
	if hint_room != get_tree().get_first_node_in_group("room"):
		clear_hint()
		return
	hint.visible = not open and (not is_instance_valid(hint_room) or not hint_room.ball.frozen)
	if hint.visible:
		hint_t -= dt
		if hint_t <= 0.0:
			clear_hint()

func hold(play = false):
	held = true
	free = play

func go():
	held = false
	free = false

func speaker(name, mood):
	var enter = who != name or not portrait.visible or not box.visible
	var react = last_mood != mood
	who = name
	last_mood = mood
	$Ui/Line/Name.text = who if who in met or who not in FACES else "???"
	$Ui/Line/Name/Mark.text = ""
	if who == "auditor" and who in met:
		$Ui/Line/Name.text = "The"
		$Ui/Line/Name/Mark.text = "AUDITOR"
	if who == "helmet":
		$Ui/Line/Name.text = player()
	elif who == "wall":
		$Ui/Line/Name.text = "behind the wall"
	elif who == "far":
		$Ui/Line/Name.text = "???"
	$Ui/Line/Name.visible = not who.is_empty()
	$Ui/Line/Tab.visible = not who.is_empty()
	var seen = who in here
	portrait.visible = FACES.has(who) and not seen
	$Ui/Line/Tab.position.x = 250 if portrait.visible else 23
	$Ui/Line/Name.position.x = 266 if portrait.visible else 39
	var wide = $Ui/Line/Name.get_minimum_size().x
	if $Ui/Line/Name/Mark.text:
		$Ui/Line/Name/Mark.position.x = wide + 9
		wide += $Ui/Line/Name/Mark.get_minimum_size().x + 9
	$Ui/Line/Tab.size.x = wide + 34
	words.paper = Color("bdbfc0") if who.is_empty() else words.PAPER
	if not portrait.visible or not (enter or react):
		return
	face.texture = FACES[who]
	face.vframes = MOODS[who].size()
	face.frame_coords = Vector2i(0, maxi(0, MOODS[who].find(mood)))
	mouth = 0
	blink_at = clock + randf_range(2.0, 4.5)
	$FaceMove.stop()
	portrait.position = Vector2(70, -120)
	portrait.scale = Vector2.ONE
	if not Set.reduce_motion:
		var move = "hop" if enter else ""
		if mood in ["mad", "hot"]:
			move = "shake"
		elif mood in ["ouch", "shock", "scared"]:
			move = "recoil"
		elif mood in ["flat", "sad", "huh"]:
			move = "squash"
		if not move.is_empty():
			$FaceMove.play(move)

func show_box():
	if box.visible:
		return
	box.show()
	$Pages.stop()
	box.modulate.a = 1.0 if Set.reduce_motion else 0.25
	if not Set.reduce_motion:
		$Pages.play("line")

func clear_border():
	$Border.stop()
	box.rotation = 0.0
	box.get_node("Crack").modulate.a = 0.0
	box.get_node("Drips").modulate.a = 0.0
	box.get_node("Ice").modulate.a = 0.0
	box.get_node("Rim").modulate = Color("ac929b")
	face.modulate = Color.WHITE

func read(line):
	show_box()
	words.put(Set.fill(line).replace("(name)", player().replace("[", "[[i][/i]")))
	voiced = 0
	var me = run
	for i in words.pages.size():
		clear_border()
		words.show_page(i)
		if Set.instant:
			words.finish()
		ready_at = -1.0
		tap_at = -1.0
		auto_at = clock + AUTO_HOLD + words.pages[i].size() * AUTO_PER_CHAR
		reading = true
		next.hide()
		await more
		if me != run:
			return

func show_key():
	next.show()
	$Key.stop()
	next.frame = 0
	next.scale = Vector2(2, 2)
	next.modulate.a = 1.0
	if not Set.reduce_motion:
		$Key.play("pop")
		$Key.queue("press")

func talk(on):
	if not on:
		mouth = 0
		return
	voiced += 1
	mouth = 1 if voiced % 3 != 0 else 0
	if voiced % 2 == 1 and not who.is_empty():
		Snd.blip(who)

func accent(tag):
	if tag == "slam":
		box.get_node("Crack").modulate.a = 1.0
		if not Set.reduce_motion:
			$FaceMove.stop()
			$FaceMove.play("zoom")
	elif tag == "cold":
		box.get_node("Ice").modulate.a = 0.76
		face.modulate = Color("aed5f1")
	elif tag == "shake" and not Set.reduce_motion:
		$FaceMove.stop()
		$FaceMove.play("shake")
	if not Set.reduce_motion and tag in ["slam", "cold"]:
		box.rotation = 0.0
		$Border.stop()
		$Border.play(tag)

func advance():
	if cards.visible:
		if not card_text.done():
			card_text.finish()
		else:
			more.emit()
		return
	if not words.done():
		if tap_at >= 0.0 and clock - tap_at <= 0.3:
			words.finish()
			ready_at = clock + 0.25
		tap_at = clock
		return
	if ready_at < 0.0 or clock < ready_at:
		return
	next.hide()
	reading = false
	mouth = 0
	Snd.play("next")
	more.emit()

func pick(opts):
	if not box.visible:
		speaker("", "ok")
		words.put("")
		words.show_page(0)
		show_box()
	for i in opts.size():
		var parts = opts[i].substr(2).rsplit(" > ", true, 1)
		var row = CHOICE.instantiate()
		row.text = Set.fill(parts[0]).replace("(name)", player())
		if Set.big_text:
			row.add_theme_font_size_override("font_size", 29)
		choices.add_child(row)
		rows.append({"row": row, "jump": parts[1]})
		row.mouse_entered.connect(select.bind(i))
		row.pressed.connect(choose.bind(i))
	choices.show()
	ready_at = clock + 0.4
	select(0, false)
	var jump = await chose
	choices.hide()
	for r in rows:
		choices.remove_child(r.row)
		r.row.queue_free()
	rows.clear()
	return jump

func select(index, sound = true):
	index = wrapi(index, 0, rows.size())
	if sound and index != sel:
		Snd.move()
	sel = index
	for i in rows.size():
		var row = rows[i].row
		row.modulate = Color("ffd18a") if i == sel else Color.WHITE
		row.get_node("Key").visible = i == sel

func choose(index):
	if rows.is_empty() or held or get_tree().paused or clock < ready_at:
		return
	Snd.play("pick")
	chose.emit(rows[index].jump)

func _input(e):
	if not open or (held and free) or get_tree().paused:
		return
	var key = 0
	if e is InputEventKey:
		key = e.keycode if e.keycode != 0 else e.physical_keycode
		if key == KEY_ESCAPE:
			if cards.visible and e.pressed and not e.echo and not skipping:
				skipping = true
				more.emit()
				get_viewport().set_input_as_handled()
			return
		if not e.pressed or e.echo:
			key = 0
	var enter = key in [KEY_ENTER, KEY_KP_ENTER]
	var hit = e.is_action_pressed("hit")
	if naming:
		return
	var captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if not rows.is_empty() and e is InputEventMouse and not captured:
		return
	get_viewport().set_input_as_handled()
	if held or auto:
		return
	if not rows.is_empty():
		if clock < ready_at:
			return
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			select(sel + (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
		elif hit or enter:
			choose(sel)
		elif key in [KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
			select(sel + (-1 if key in [KEY_UP, KEY_W] else 1))
		elif key >= KEY_1 and key < KEY_1 + rows.size():
			choose(key - KEY_1)
		return
	if reading and (hit or enter):
		advance()

func _process(dt):
	if get_tree().paused:
		hint.hide()
		return
	tick_hint(dt)
	if not open or held:
		return
	clock += dt
	var fixed = Set.reduce_motion
	if naming:
		unlock_mouse()
	if cards.visible:
		card_text.tick(dt, Set.text_speed, fixed)
		if reading and card_text.done():
			card_t -= dt
			if card_t <= 0.0:
				more.emit()
	if box.visible:
		words.tick(dt, Set.text_speed, fixed)
		if words.done():
			mouth = 0
			if reading and ready_at < 0.0:
				ready_at = clock + 0.25
		var up = reading and ready_at >= 0.0 and clock >= ready_at
		if auto:
			if up and clock >= auto_at and clock >= ready_at + 0.6:
				reading = false
				more.emit()
			up = false
		if up and not next.visible:
			show_key()
		elif not up:
			next.hide()
		if portrait.visible:
			if clock > blink_at + 0.14:
				blink_at = clock + randf_range(2.5, 5.0)
			face.frame_coords.x = 2 if not fixed and clock >= blink_at else mouth
