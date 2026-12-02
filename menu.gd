extends CanvasLayer

signal start
signal resume
signal restart_room
signal to_title
signal got_up
signal new_game

const PAPER = Color("e8dcc8")
const AMBER = Color("ffd18a")
const ROOM_NAMES = {"shaft": "the drop", "landing": "the landing", "hall": "the hall", "tower": "the tower", "bear_house": "ida's room", "clicks": "the clicking room", "arena": "pike's arena", "counting": "the door", "way_out": "outside"}

var is_open = false
var playing = false
var page = ""
var home = "title"
var sel = 0
var rows = []
var paint = {}
var lost = 0.0
var had = false
var ember = 1.0
var paused_here = false
var bound = null
var can_restart = true
var back_to = "title"
var waiting = null

@onready var ui = $Ui
@onready var stage = $Ui/Stage
@onready var panel = $Ui/Stage/Panel
@onready var title_ui = $Ui/Stage/Title
@onready var shaft = $Ui/Stage/Shaft
@onready var corners = $Ui/Stage/Pick
var settings = Set

func _ready():
	ui.resized.connect(place)
	title_ui.get_node("quit").visible = not OS.has_feature("web")
	for branch in [title_ui, panel.get_node("pause"), panel.get_node("settings"), panel.get_node("access"), panel.get_node("controls"), panel.get_node("credits"), panel.get_node("death")]:
		for b in branch.get_children():
			if not b is Button:
				continue
			b.mouse_entered.connect(hover.bind(b))
			b.button_down.connect(push.bind(b))
			b.button_up.connect(release)
			b.pressed.connect(activate.bind(b))
			var value = b.get_node_or_null("Value")
			if value is HSlider:
				value.set_value_no_signal(settings.get(b.get_meta("action")))
				readout(b, value.value)
				value.value_changed.connect(change.bind(b))
				value.drag_started.connect(push.bind(b))
				value.drag_ended.connect(func(_changed): release())
			elif value is CheckBox:
				value.set_pressed_no_signal(settings.get(b.get_meta("action")))
				value.toggled.connect(change.bind(b))
				value.button_down.connect(push.bind(b))
				value.button_up.connect(release)
			if value:
				value.mouse_entered.connect(hover.bind(b))
	settings.changed.connect(func(k):
		if k == "keys":
			show_keys())
	show_keys()
	place()

func show_keys():
	for b in panel.get_node("controls").get_children():
		if b.has_meta("bind"):
			b.get_node("Readout").text = settings.key_name(b.get_meta("bind"))

func place():
	var fit = minf(ui.size.x / 1280.0, ui.size.y / 720.0)
	stage.scale = Vector2.ONE * maxf(0.01, fit)
	stage.position = ((ui.size - Vector2(1280, 720) * fit) * 0.5).round()
	if is_open:
		move_pick(false)

func title():
	playing = false
	thaw()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	shaft.park()
	stack()
	show_page("title")

# new game only shows up once theres a save. shove the rest up so theres no hole
func stack():
	title_ui.get_node("new_game").visible = FileAccess.file_exists("user://save.cfg")
	var y = 363
	for b in title_ui.get_children():
		if b is Button and b.visible:
			b.position.y = y
			y += 54

func hide_title():
	close()
	playing = true

func pause():
	if is_open or not playing:
		return
	pause_tree()
	settings.muffle(true)
	Snd.play("window")
	var game = bound
	if game:
		panel.get_node("pause/Where").text = ROOM_NAMES.get(game.ROOMS[game.at], "")
		var n = game.get_node("return_by_death").deaths
		var back = panel.get_node("pause/Back")
		back.text = ""
		if n == 1:
			back.text = "came back once"
		elif n > 1:
			back.text = "came back %d times" % n
	show_page("pause")

func pause_tree():
	paused_here = paused_here or not get_tree().paused
	if bound:
		bound.set_process(false)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func dead(words):
	pause_tree()
	panel.get_node("death/Line").text = words
	Snd.play("window")
	show_page("death")
	await got_up

func thaw():
	if paused_here:
		get_tree().paused = false
		paused_here = false
	if bound:
		bound.set_process(true)
	settings.muffle(false)

func close():
	is_open = false
	page = ""
	ui.hide()
	shaft.hide()
	shaft.get_node("Dark").hide()
	thaw()
	if bound:
		bound.set_process_input(true)

func moving():
	return not settings.reduce_motion

func show_page(which):
	var old = page
	page = which
	is_open = true
	if bound:
		bound.set_process_input(false)
	if page in ["title", "pause"]:
		home = page
	$Motion.stop()
	$Spark.stop()
	panel.position = Vector2(360, 76)
	panel.modulate = Color.WHITE
	var on_title = page == "title"
	shaft.visible = home == "title"
	shaft.get_node("Dark").visible = shaft.visible
	title_ui.visible = on_title
	panel.visible = not on_title
	$Ui/Shade.visible = not on_title
	ui.show()
	waiting = null
	show_keys()
	for p in ["pause", "settings", "access", "controls", "credits", "death"]:
		panel.get_node(p).visible = page == p
	panel.get_node("pause/Row1").disabled = not can_restart
	rows.clear()
	var list = title_ui if on_title else panel.get_node(page)
	for b in list.get_children():
		if b is Button and b.visible:
			rows.append(b)
	sel = 0
	ember = 1.0
	corners.hide()
	if moving() and not on_title:
		$Motion.play("death" if page == "death" else "open")
	elif page == "death":
		panel.get_node("death/Helmet").position = Vector2(490, 124)
		panel.get_node("death/Helmet").rotation = 0
	if on_title or old == "title":
		shaft.park()
	move_pick(false)
	paint_rows()

func hover(b):
	var index = rows.find(b)
	if index >= 0:
		select(index)

func select(index, sound = true):
	index = wrapi(index, 0, rows.size())
	if sel == index:
		return
	sel = index
	if sound:
		Snd.play("move")
		if moving():
			$Spark.stop()
			$Spark.play("spark")
	move_pick(moving())
	paint_rows()

func move_pick(move):
	if rows.is_empty():
		return
	var b = rows[sel]
	var at = title_ui.position if page == "title" else panel.position
	var rect = Rect2(at + b.position, b.size)
	corners.follow(rect.grow(2), b.disabled, move)

func paint_rows():
	for i in rows.size():
		var b = rows[i]
		var ink = Color("797386") if b.disabled else PAPER
		if page == "title":
			var light = shaft.lit(b.position + Vector2(140, 12))
			ink = Color("696176").lerp(ink, light)
			var lit_ink = Color("c7a789").lerp(AMBER, light)
			if i == sel:
				ink = ink.lerp(lit_ink, ember)
		elif i == sel and not b.disabled:
			ink = ink.lerp(AMBER, ember)
		if b.is_pressed():
			ink = Color("f2a63b")
		if paint.get(b) == ink:
			continue
		paint[b] = ink
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			b.add_theme_color_override(state, ink)

func push(b):
	hover(b)
	if not b.disabled:
		corners.press("down", moving())

func release():
	corners.press("release", moving())

func readout(b, value):
	var out = b.get_node_or_null("Readout")
	if out:
		out.text = "%d%%" % roundi(value * 100.0)

func change(value, b):
	readout(b, value)
	settings.change(b.get_meta("action"), value)
	Snd.play("pick")
	if not moving():
		corners.press("", false)
		ember = 1.0

func activate(b):
	if b.disabled:
		return
	hover(b)
	var widget = b.get_node_or_null("Value")
	if widget is CheckBox:
		widget.button_pressed = not widget.button_pressed
		return
	if widget is HSlider:
		return
	Snd.play("pick")
	match b.get_meta("action"):
		"start":
			hide_title()
			capture()
			start.emit()
		"new_game":
			hide_title()
			capture()
			new_game.emit()
		"resume":
			close()
			capture()
			resume.emit()
		"restart_room":
			close()
			capture()
			restart_room.emit()
		"to_title":
			title()
			to_title.emit()
		"settings", "access", "controls", "credits":
			Snd.play("window")
			back_to = page if page == "settings" else home
			show_page(b.get_meta("action"))
		"bind":
			waiting = b
			b.get_node("Readout").text = "press a key"
		"reset_keys":
			settings.reset_keys()
		"back":
			back()
		"get_up":
			close()
			capture()
			got_up.emit()
		"quit":
			get_tree().quit()

func capture():
	lost = 0.0
	had = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if OS.has_feature("web") and settings.fullscreen:
			settings.apply_screen()

func back():
	match page:
		"pause":
			activate(rows[0])
		"settings":
			Snd.play("next")
			show_page(home)
		"access", "controls", "credits":
			Snd.play("next")
			show_page(back_to)

func _input(e):
	var key = 0
	if e is InputEventKey and e.pressed and not e.echo:
		key = e.keycode if e.keycode != 0 else e.physical_keycode
	if not is_open:
		if playing and key == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			pause()
		return
	if $Loading.visible:
		get_viewport().set_input_as_handled()
		return
	if waiting:
		if (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed):
			get_viewport().set_input_as_handled()
			var code = 0
			if e is InputEventKey:
				code = e.physical_keycode if e.physical_keycode != 0 else e.keycode
			if code != 0 and code != KEY_ESCAPE:
				settings.bind(waiting.get_meta("bind"), code)
				Snd.play("pick")
			else:
				Snd.play("next")
			waiting = null
			show_keys()
		return
	if page == "title" and e is InputEventMouse:
		var at = stage.get_global_transform().affine_inverse() * e.position
		if e is InputEventMouseMotion:
			shaft.steer(at)
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and shaft.click(at):
			get_viewport().set_input_as_handled()
			return
	if page == "credits":
		var scroll = panel.get_node("credits/Scroll")
		if key in [KEY_UP, KEY_W] or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP):
			scroll.scroll_vertical -= 48
			get_viewport().set_input_as_handled()
			return
		if key in [KEY_DOWN, KEY_S] or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			scroll.scroll_vertical += 48
			get_viewport().set_input_as_handled()
			return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		select(sel + (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1))
		get_viewport().set_input_as_handled()
	if key == 0:
		return
	get_viewport().set_input_as_handled()
	if key == KEY_ESCAPE:
		back()
	elif key in [KEY_UP, KEY_DOWN, KEY_W, KEY_S, KEY_TAB]:
		if page == "title":
			shaft.park()
		select(sel + (-1 if key in [KEY_UP, KEY_W] or (key == KEY_TAB and e.shift_pressed) else 1))
	elif key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or (page == "death" and key == KEY_R):
		corners.press("press", moving())
		activate(rows[sel])
	elif key in [KEY_LEFT, KEY_RIGHT, KEY_A, KEY_D]:
		var widget = rows[sel].get_node_or_null("Value")
		if widget is HSlider:
			widget.value += widget.step * (-1 if key in [KEY_LEFT, KEY_A] else 1)
		elif widget is CheckBox:
			widget.button_pressed = not widget.button_pressed

func _process(dt):
	if not is_open:
		if playing and DisplayServer.get_name() != "headless":
			# browsers refuse the lock for a sec after esc, thats not a pause
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				had = true
				lost = 0.0
			elif had:
				lost += dt
				if lost > 0.28:
					pause()
		return
	$Ui/Shade.color.a = 1.0 if settings.reduce_transparency else 0.745
	shaft.still = not moving()
	paint_rows()
	if $Motion.current_animation in ["open", "death"]:
		move_pick(false)
