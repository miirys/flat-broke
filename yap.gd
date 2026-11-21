extends CanvasLayer

signal cue(name)

const COLORS = {
	"marl": Color("6fb4ff"), "ida": Color("e6d9b8"),
	"pike": Color("e08a5a"), "helmet": Color("d8dde3")
}
const VIEWS = {
	"marl": Vector2(0.42, 1.75), "ida": Vector2(1.54, 1.93),
	"pike": Vector2(1.68, 2.18), "helmet": Vector2(0.16, 1.52)
}
var open = false
var here = []
var held = false
var tap = false
var typing = false
var who = ""
var mood = ""
var clock = 0.0
var sel = 0
var picked = -1
var rows = []
var shift
var slide
var anim
@onready var ui = $Ui
@onready var port = $Ui/Shot/Port
@onready var stage = $Ui/View/Stage
@onready var words = $Ui/Line/Clip/Words
@onready var arrow = $Ui/Line/Arrow
@onready var box = $Ui/Window
@onready var note = $Ui/Window/Pad/Stack/Note
@onready var choices = $Ui/Choices

func say(key):
	if open:
		return
	var txt = FileAccess.get_file_as_string("res://story/%s.txt" % key)
	if FileAccess.get_open_error() != OK:
		push_warning("missing story: " + str(key))
		return
	var lines = []
	var labs = {"end": -1}
	for raw in txt.split("\n"):
		var s = raw.strip_edges()
		if s.is_empty() or s.begins_with("//"):
			continue
		if s.begins_with("#"):
			labs[s.substr(1).strip_edges()] = lines.size()
		else:
			lines.append(s)
	open = true
	who = ""
	port.hide()
	ui.show()
	bars(true)
	var i = 0
	while i >= 0 and i < lines.size():
		var s = lines[i]
		i += 1
		if s.begins_with("sys:"):
			box.show()
			box.scale.y = 0.12
			create_tween().tween_property(box, "scale:y", 1.0, 0.19).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Snd.play("window")
			$Ui/Line.hide()
			note.text = s.substr(4).strip_edges()
			while i < lines.size() and lines[i].begins_with("sys:"):
				note.append_text("\n" + lines[i].substr(4).strip_edges())
				i += 1
			await wait_next()
			continue
		box.hide()
		if s.begins_with("@cue "):
			cue.emit(s.substr(5).strip_edges())
			while held:
				await get_tree().process_frame
		elif s.begins_with("->"):
			i = labs.get(s.substr(2).strip_edges(), -1)
			await get_tree().process_frame
		elif s.begins_with("?"):
			var opts = [s]
			while i < lines.size() and lines[i].begins_with("?"):
				opts.append(lines[i])
				i += 1
			i = labs.get(await pick(opts), -1)
		elif ":" in s:
			await line(s.split(":", true, 1))
	var t = bars(false)
	t.parallel().tween_property(ui, "modulate:a", 0.0, 0.20)
	await t.finished
	ui.hide()
	ui.modulate.a = 1.0
	$Ui/Line.hide()
	box.hide()
	if anim:
		anim.stop()
	anim = null
	for a in ["left", "right", "forward", "back", "squash"]:
		Input.action_release(a)
	open = false
	here = []

func hold():
	held = true

func go():
	held = false

func bars(on):
	var t = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property($Ui/Top/Band, "position:y", 0.0 if on else -24.0, 0.22)
	t.tween_property($Ui/Bottom/Band, "position:y", -24.0 if on else 0.0, 0.22)
	return t

func line(parts):
	var bits = parts[0].split(" ", false, 1)
	mood = bits[1].strip_edges() if bits.size() > 1 else "ok"
	portrait(bits[0])
	$Ui/Line.show()
	words.text = parts[1].strip_edges()
	words.visible_characters = 0
	var plain = words.get_parsed_text()
	var count = words.get_line_count()
	var letters = 0
	for first in range(0, count, 2):
		var stop = words.get_line_range(first + 2).x if first + 2 < count else plain.length()
		words.position.y = -words.get_line_offset(first)
		tap = false
		typing = true
		var time = 0.0
		while words.visible_characters < stop and not tap and not Input.is_key_pressed(KEY_CTRL):
			await get_tree().process_frame
			time += get_process_delta_time()
			while time >= 0.0 and words.visible_characters < stop and not tap:
				var c = plain.substr(words.visible_characters, 1)
				words.visible_characters += 1
				if not c.is_empty() and c != " " and c != "\n" and not c in ".,!?":
					letters += 1
					if letters % 2 == 0:
						Snd.blip("you" if who == "helmet" else who)
				time -= 1.0 / 42.0 + (0.11 if c in [".", "!", "?"] else 0.055 if c == "," else 0.0)
		words.visible_characters = stop
		typing = false
		arrow.show()
		await wait_next()
		arrow.hide()

func wait_next():
	tap = false
	while not tap and not Input.is_key_pressed(KEY_CTRL):
		await get_tree().process_frame
	if not tap:
		await get_tree().create_timer(0.065).timeout
	Snd.play("next")

func pick(opts):
	var labs = []
	for i in opts.size():
		var parts = opts[i].substr(1).rsplit(">", true, 1)
		var row = $Ui/Choices/Strip.duplicate()
		choices.add_child(row)
		row.position.y = (i - (opts.size() - 1) * 0.5) * 54
		row.get_node("Text").text = "%d   %s" % [i + 1, parts[0].strip_edges()]
		row.show()
		rows.append(row)
		labs.append(parts[-1].strip_edges())
	picked = -1
	select(0)
	while picked < 0:
		await get_tree().process_frame
	Snd.play("pick")
	shift.kill()
	for row in rows:
		row.queue_free()
	rows.clear()
	return labs[picked]

func select(n):
	sel = wrapi(n, 0, rows.size())
	if shift:
		shift.kill()
	shift = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in rows.size():
		var row = rows[i]
		var hot = i == sel
		shift.tween_property(row, "position:x", -22.0 if hot else 0.0, 0.14)
		row.get_node("Ink").color = Color("e7e9e9") if hot else Color("181c22ed")
		row.get_node("Text").modulate = Color("181c22") if hot else Color("e7e9e9")

func _input(e):
	if not open or get_tree().paused:
		return
	get_viewport().set_input_as_handled()
	if held:
		return
	var click = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed
	if click or e is InputEventMouseMotion:
		tap = tap or (click and rows.is_empty())
		for i in rows.size():
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and rows[i].get_global_rect().has_point(e.position):
				if sel != i:
					select(i)
				if click:
					picked = i
				break
	if click and rows.is_empty():
		tap = true
	elif click and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		picked = sel
	if e is InputEventMouseButton and e.pressed and not rows.is_empty():
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			select(sel - 1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			select(sel + 1)
	if not e is InputEventKey or not e.pressed or e.echo:
		return
	var k = e.keycode
	var next = k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]
	if rows.is_empty():
		tap = tap or next
	elif k in [KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
		select(sel + (-1 if k in [KEY_UP, KEY_W] else 1))
	elif next:
		picked = sel
	elif k >= KEY_1 and k <= KEY_9 and k - KEY_1 < rows.size():
		picked = k - KEY_1

func portrait(name):
	var model = stage.get_node_or_null(name)
	var player = name == "helmet"
	$Ui/Line/Name.text = "you" if player else name
	$Ui/Line/Name.modulate = COLORS.get(name, Color.WHITE)
	$Ui/Line/Mark.color = $Ui/Line/Name.modulate
	if name != who:
		if anim:
			anim.stop()
		for kid in stage.get_children():
			kid.visible = kid == model
		who = name
		anim = model.find_child("AnimationPlayer") if model else null
		port.visible = model != null and not name in here
		if model:
			var view = VIEWS[name]
			$Ui/View/Camera.position.y = view.x
			$Ui/View/Camera.size = view.y
			var side = Vector2(-566, -176) if player else Vector2(-5, -270)
			port.scale = Vector2.ONE * (0.72 if player else 1.0)
			port.modulate.a = 0.0
			port.position = side + Vector2(-40 if player else 40, 0)
			if slide:
				slide.kill()
			slide = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			slide.tween_property(port, "position", side, 0.29)
			slide.tween_property(port, "modulate:a", 1.0, 0.24)
	if anim:
		var move = {"taunt": "Taunt", "hit": "Hit_A"}.get(mood, "Idle") if who == "pike" else "Idle"
		anim.play(move, 0.12)

func _process(dt):
	if not open:
		return
	clock += dt
	arrow.position.y = 116.0 + sin(clock * 5.5) * 3.0
	if anim and not anim.is_playing():
		anim.play("Idle")
	if who == "marl":
		var mouth = mood == "ok" and typing and sin(clock * 26.0) > 0.0
		var face = "face_talk" if mouth else "face_" + mood
		var marl = $Ui/View/Stage/marl
		face = face if marl.has_node(face) else "face_ok"
		for mesh in marl.get_children():
			mesh.visible = mesh.name == "body" or mesh.name == face
		var wob = sin(clock * (12.0 if mood == "scared" else 5.0)) * (0.075 if mood == "scared" else 0.029)
		marl.scale = Vector3(1.0 + wob, 1.0 - wob, 1.0 + wob)
	if who == "helmet":
		$Ui/View/Stage/helmet.rotation.z = sin(clock * 8.0) * (0.11 if typing else 0.025)
