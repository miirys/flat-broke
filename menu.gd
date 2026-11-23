extends CanvasLayer

signal start
signal resume
signal restart_room
signal to_title
signal got_up

const FONT = preload("res://fonts/PixelifySans-Medium.ttf")
const PICKED = preload("res://ui/picked.png")
const KEYCAP = preload("res://ui/key.png")
const TRACK = preload("res://ui/track.png")
const KNOB = preload("res://ui/knob.png")
const OFF = preload("res://ui/tick.png")
const ON = preload("res://ui/ticked.png")
const PAPER = Color("f4ebdf")
const AMBER = Color("f2a63b")
const CREDITS = """Models
Kay Lousberg · KayKit (CC0)
Helmet, slime and cell · low mana

Music
Kistol, Memoraphile, Aureolus_Omicron
Skeletor, Johnny S. (CC0)
Otto Halmen (CC BY 3.0) · Wolfgang_ (CC BY 4.0)
Juhani Junkala (CC0) · Joth (CC0)

Type
Pixelify Sans, M PLUS Rounded 1c, Press Start 2P (OFL)"""

var is_open = false
var playing = false
var page = ""
var home = "title"
var sel = 0
var rows = []
var items = []
var drift = 0.0
var slide
var nudge
var lost = 0.0
var clock = 0.0
var paused_here = false

@onready var ui = $Ui
@onready var card = $Ui/Card
@onready var list = $Ui/Rows
@onready var cursor = $Ui/Rows/Cursor
@onready var settings = get_node_or_null("/root/Set")

func _ready():
	ui.resized.connect(place)

func title():
	playing = false
	thaw()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show_page("title")

func hide_title():
	close()
	playing = true
	lost = 0.0

func pause():
	if is_open:
		return
	playing = true
	paused_here = not get_tree().paused
	get_tree().paused = true
	if settings:
		settings.muffle(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Snd.play("window")
	show_page("pause")

func dead(text):
	if page == "death" and is_open:
		await got_up
		return
	if not get_tree().paused:
		paused_here = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$Ui/Death/Line.text = text
	show_page("death")
	var helmet = $Ui/Death/Helmet
	helmet.position = Vector2(0, -60)
	helmet.rotation = 0.0
	if moving():
		helmet.position = Vector2(-10, -73)
		helmet.rotation = -0.2
		var t = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(helmet, "position", Vector2(0, -60), 0.22)
		t.tween_property(helmet, "rotation", 0.0, 0.22)
	await got_up

func thaw():
	if paused_here:
		get_tree().paused = false
		paused_here = false
	if settings:
		settings.muffle(false)

func close():
	is_open = false
	page = ""
	ui.hide()
	thaw()

func moving():
	return not settings or not settings.reduce_motion

func show_page(which):
	var old = page
	page = which
	is_open = true
	if page in ["title", "pause"]:
		home = page
	if slide:
		slide.kill()
	if nudge:
		nudge.kill()
	for item in items:
		item.hide()
		item.queue_free()
	items.clear()
	rows.clear()
	sel = 0
	drift = 0.0
	ui.show()
	$Ui/Title.visible = page == "title"
	$Ui/Death.visible = page == "death"
	card.visible = page not in ["title", "death"]
	cursor.visible = page != "death"
	$Ui/Dim.color = Color.BLACK if page == "death" else Color(0.02, 0.012, 0.059, 0.67 if home == "title" else 0.54)
	$Ui/Title/Logo/Lit.visible = true

	match page:
		"title":
			row("start", &"start", 0)
			row("settings", &"settings", 54)
			row("credits", &"credits", 108)
			if not OS.has_feature("web"):
				row("quit", &"quit", 162)
		"pause":
			heading("paused")
			row("resume", &"resume", 78)
			row("restart room", &"restart_room", 147)
			row("settings", &"settings", 216)
			row("controls", &"controls", 285)
			row("quit to title", &"to_title", 354)
		"settings":
			heading("settings")
			setting("music", "music", 76, 0.0, 1.0)
			setting("sound", "sfx", 124, 0.0, 1.0)
			setting("mouse sensitivity", "mouse", 172, 0.5, 2.0)
			setting("text speed", "text_speed", 220, 0.5, 2.0)
			setting("screen shake", "shake", 268)
			setting("reduce motion", "reduce_motion", 316)
			setting("fullscreen", "fullscreen", 364)
			row("back", &"back", 429)
		"controls":
			heading("controls")
			caps("move", ["W", "A", "S", "D"], 85)
			caps("jump / drop", ["Space"], 151)
			caps("hit", ["Click", "J"], 217)
			caps("pause", ["Esc"], 283)
			row("back", &"back", 429)
		"credits":
			heading("credits")
			var body = label_at(CREDITS, Vector2(18, 70), Vector2(404, 348), 20)
			body.add_theme_constant_override("line_spacing", 2)
			row("back", &"back", 429)
	place()
	select(0, false)
	if page == "pause" and old.is_empty() and moving():
		drift = 64.0
		slide = create_tween()
		slide.tween_property(self, "drift", 0.0, 0.31).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		place()

func place():
	card.position.y = (ui.size.y - card.size.y) * 0.5 + roundf(drift)
	if page == "title":
		list.position = $Ui/Title.position + Vector2(0, 114)
	else:
		list.position = card.position + Vector2(54, 0)

func label_at(words, at, dims, px):
	var label = Label.new()
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = at
	label.size = dims
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", PAPER)
	list.add_child(label)
	items.append(label)
	return label

func heading(words):
	var label = label_at(words, Vector2(18, 26), Vector2(350, 42), 34)
	label.add_theme_color_override("font_color", AMBER)

func patch(parent, tex, at, dims, margin):
	var pic = NinePatchRect.new()
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = at
	pic.scale = Vector2(3, 3)
	pic.size = dims / 3.0
	pic.texture = tex
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		pic.set_patch_margin(side, margin)
	parent.add_child(pic)
	return pic

func row(words, action, y, height = 48):
	var b = Button.new()
	b.position = Vector2(0, y)
	b.size = Vector2(420, height)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	for style in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	list.add_child(b)
	items.append(b)
	var strip = patch(b, PICKED, Vector2.ZERO, b.size, 8)
	var label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.position = Vector2(18, 0)
	label.size = Vector2(260, height)
	label.text = words
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 27)
	b.add_child(label)
	var index = rows.size()
	rows.append({"button": b, "strip": strip, "label": label, "action": action, "y": y, "widget": null})
	b.mouse_entered.connect(select.bind(index))
	b.pressed.connect(activate.bind(index))
	return b

func setting(words, key, y, lo = 0.0, hi = 0.0):
	var b = row(words, key, y, 45)
	if not settings:
		return
	var index = rows.size() - 1
	var widget
	if hi > lo:
		widget = HSlider.new()
		widget.position = Vector2(246, 5)
		widget.scale = Vector2(3, 3)
		widget.size = Vector2(50, 12)
		widget.min_value = lo
		widget.max_value = hi
		widget.step = 0.05
		widget.value = settings.get(key)
		widget.scrollable = false
		var track = StyleBoxTexture.new()
		track.texture = TRACK
		track.content_margin_top = 4
		track.content_margin_bottom = 4
		widget.add_theme_stylebox_override("slider", track)
		widget.add_theme_stylebox_override("grabber_area", StyleBoxEmpty.new())
		widget.add_theme_stylebox_override("grabber_area_highlight", StyleBoxEmpty.new())
		widget.add_theme_icon_override("grabber", KNOB)
		widget.add_theme_icon_override("grabber_highlight", KNOB)
		widget.value_changed.connect(change.bind(index))
	else:
		widget = CheckBox.new()
		widget.position = Vector2(354, 2)
		widget.scale = Vector2(3, 3)
		widget.size = Vector2(14, 14)
		for style in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			widget.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		widget.add_theme_icon_override("checked", ON)
		widget.add_theme_icon_override("unchecked", OFF)
		widget.button_pressed = settings.get(key)
		widget.toggled.connect(change.bind(index))
	widget.focus_mode = Control.FOCUS_NONE
	widget.mouse_entered.connect(select.bind(index))
	b.add_child(widget)
	rows[index].widget = widget

func caps(words, keys, y):
	label_at(words, Vector2(18, y + 12), Vector2(164, 36), 25)
	var x = 165
	for key in keys:
		var w = 57 if key.length() == 1 else 96
		var pic = patch(list, KEYCAP, Vector2(x, y), Vector2(w, 51), 7)
		items.append(pic)
		var label = label_at(key, Vector2(x, y), Vector2(w, 48), 22)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		x += w + 6

func select(index, sound = true):
	if rows.is_empty():
		return
	index = wrapi(index, 0, rows.size())
	if index != sel and sound:
		Snd.play("move")
	sel = index
	if nudge:
		nudge.kill()
	if moving() and sound:
		nudge = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in rows.size():
		var r = rows[i]
		r.strip.visible = i == sel and page != "title"
		r.label.modulate = AMBER if i == sel else Color.WHITE
		var x = 4.0 if i == sel and moving() else 0.0
		if moving() and sound:
			nudge.tween_property(r.button, "position:x", x, 0.17)
		else:
			r.button.position.x = x
	cursor.position = Vector2(-17, rows[sel].y + rows[sel].button.size.y * 0.5)

func change(value, index):
	select(index, false)
	settings.change(rows[index].action, value)
	Snd.play("pick")
	if not moving():
		select(index, false)

func activate(index):
	select(index, false)
	var r = rows[index]
	if r.widget is CheckBox:
		r.widget.button_pressed = not r.widget.button_pressed
		return
	if r.widget is HSlider:
		return
	Snd.play("pick")
	match r.action:
		&"start":
			hide_title()
			capture()
			start.emit()
		&"resume":
			close()
			capture()
			resume.emit()
		&"restart_room":
			close()
			capture()
			restart_room.emit()
		&"to_title":
			title()
			to_title.emit()
		&"settings", &"controls", &"credits":
			Snd.play("window")
			show_page(str(r.action))
		&"back":
			show_page(home)
		&"quit":
			get_tree().quit()

func capture():
	lost = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if OS.has_feature("web") and settings and settings.fullscreen:
		settings.apply_screen()

func back():
	match page:
		"pause":
			activate(0)
		"settings", "controls", "credits":
			Snd.play("next")
			show_page(home)

func _input(e):
	var key = 0
	if e is InputEventKey and e.pressed and not e.echo:
		key = e.keycode if e.keycode != 0 else e.physical_keycode
	var click = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if not is_open:
		if playing and key == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			pause()
		return
	if page == "death":
		if key == KEY_SPACE or key == KEY_ENTER or click:
			get_viewport().set_input_as_handled()
			Snd.play("next")
			close()
			playing = true
			capture()
			got_up.emit()
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			get_viewport().set_input_as_handled()
			select(sel + (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
	if key == 0:
		return
	get_viewport().set_input_as_handled()
	if key == KEY_ESCAPE:
		back()
	elif key in [KEY_UP, KEY_DOWN, KEY_W, KEY_S, KEY_TAB]:
		select(sel + (-1 if key in [KEY_UP, KEY_W] or (key == KEY_TAB and e.shift_pressed) else 1))
	elif key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		activate(sel)
	elif key in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		var widget = rows[sel].widget
		if widget is HSlider:
			widget.value += widget.step * (-1 if key in [KEY_LEFT, KEY_A] else 1)
		elif widget is CheckBox:
			widget.button_pressed = not widget.button_pressed

func _process(dt):
	if not is_open:
		if playing and DisplayServer.get_name() != "headless":
			lost = 0.0 if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else lost + dt
			if lost > 0.28:
				pause()
		return
	clock += dt
	if slide and slide.is_running():
		place()
	elif drift == 0.0 and card.visible:
		place()
	cursor.frame = int(clock * 6.0) % 3 if moving() else 0
	if page == "title":
		$Ui/Title/Logo/Lit.visible = not moving() or fmod(clock, 3.7) < 3.43 or fmod(clock, 3.7) > 3.57
