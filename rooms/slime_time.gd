extends Room

signal clicked

var waiting = false
var slow = false
var focus_k = 0.0
var light_at = 0.0
var sun_at = 0.0
var lights = {}
var tag
var door
var wall

func start():
	var rimmy = game.rimmy
	ball.frozen = true
	ball.vel = Vector3(0, -19, 0)
	cam.fall = 1.0
	rimmy.follow = false
	rimmy.hide()
	rimmy.global_position = $slime_from.global_position
	rimmy.aim = rimmy.global_position
	set_door()
	while ball.global_position.y > 0.6:
		await get_tree().physics_frame
	$anim.play("thud")
	var t = create_tween()
	t.tween_property(cam, "fall", 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Fx.bits(ball.global_position, Color("3f4167"), 24, 8.0)
	cam.shot = $look
	await wait(2.1)
	cam.shot = null
	Dim.set_flat(true, lane, 0.9)
	await wait(1.0)
	meet(rimmy)

func _input(e):
	var f = e is InputEventKey and e.pressed and (e.keycode == KEY_F or e.physical_keycode == KEY_F)
	if waiting and not e.is_echo() and (f or (e is InputEventAction and e.is_action_pressed("hit"))):
		get_viewport().set_input_as_handled()
		waiting = false
		clicked.emit()

func meet(rimmy):
	Snd.music("halls", 2.0)
	rimmy.show()
	rimmy.pace = 4.8
	rimmy.aim = Vector3(ball.global_position.x + 3.5, rimmy.global_position.y, lane)
	while abs(rimmy.global_position.x - rimmy.aim.x) > 0.5:
		var was = sin(rimmy.hop)
		await get_tree().process_frame
		if was > 0.0 and sin(rimmy.hop) <= 0.0:
			Snd.play("slop", randf_range(0.9, 1.1), -6.0)
	rimmy.aim = rimmy.global_position
	rimmy.pace = 1.5
	ball.vel = Vector3.ZERO
	ball.set_physics_process(false)
	light_at = game.env.ambient_light_energy
	sun_at = game.get_node("sun").light_energy
	for lamp in get_tree().get_nodes_in_group("lamps"):
		if is_ancestor_of(lamp):
			lights[lamp] = lamp.power
	ball.pic.shaded = false
	slow = true
	Fx.stop_till = 0
	Fx.set_process(false)
	Snd.play("alert", 0.8, -6.0)
	var t = create_tween().set_ignore_time_scale()
	t.tween_method(focus, 0.0, 1.0, 0.40).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tag = make_tag()
	waiting = true
	await clicked
	tag.hide()
	t.kill()
	t = create_tween().set_ignore_time_scale()
	t.tween_method(focus, focus_k, 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await t.finished
	stop_slow()
	await go_at(rimmy)
	Talk.cue.connect(cue)
	await Talk.say("landing")
	Talk.cue.disconnect(cue)
	rimmy.feel("")
	rimmy.follow = true
	ball.set_physics_process(true)
	ball.vel = Vector3(-2, 6, 0)
	ball.frozen = false
	safe = Vector3(8, 1, lane)
	safe_flat = true

func focus(k):
	focus_k = k
	Engine.time_scale = lerpf(1.0, 0.15, k)
	cam.close = k if not Set.reduce_motion else 0.0
	game.env.ambient_light_energy = light_at * lerpf(1.0, 0.25, k)
	game.get_node("sun").light_energy = sun_at * (1.0 - k)
	for lamp in lights:
		lamp.power = lights[lamp] * lerpf(1.0, 0.18, k)
	game.rimmy.pic.tint = Color.WHITE.darkened(k * 0.38)

func stop_slow():
	slow = false
	Engine.time_scale = 1.0
	Fx.set_process(true)
	ball.pic.shaded = true

func _exit_tree():
	if slow:
		stop_slow()
		if is_instance_valid(game.get_node_or_null("sun")):
			game.get_node("sun").light_energy = sun_at
		if is_instance_valid(game.rimmy.pic):
			game.rimmy.pic.tint = Color.WHITE
	if Talk.held and Talk.cue.is_connected(cue):
		Talk.go()

func make_tag():
	var tag_at = Node3D.new()
	add_child(tag_at)
	tag_at.global_position = ball.global_position + Vector3(0.55, 1.05, 0.05)
	var cap = Sprite3D.new()
	cap.texture = preload("res://ui/frame.png")
	cap.pixel_size = 0.0039
	cap.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cap.no_depth_test = true
	tag_at.add_child(cap)
	for word in ["F", "attack"]:
		var label = Label3D.new()
		label.text = word
		label.font = preload("res://fonts/pixel.ttf")
		label.font_size = 22
		label.pixel_size = 0.012
		label.modulate = Color("ffe4b4")
		label.outline_size = 0
		label.no_depth_test = true
		label.render_priority = 1
		label.position = Vector3(0, 0, 0.01)
		if word == "attack":
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			label.position.x = 0.25
		tag_at.add_child(label)
	return tag_at

func go_at(rimmy):
	ball.look = Vector3.RIGHT
	var from = ball.global_position
	var to = Vector3(rimmy.global_position.x - 1.2, from.y, lane)
	ball.squash_n = Vector3.RIGHT
	ball.squash = 0.3
	Snd.play("scrape", 1.3, -6.0)
	var t = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var back = from + Vector3(-0.22, 0.04, 0)
	t.tween_method(ball.slide_to, from, back, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(Snd.play.bind("lunge"))
	t.tween_property(ball, "lunge", 1.0, 0.0)
	t.tween_method(ball.slide_to, back, to, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	await t.finished
	rimmy.feel("scared")
	Snd.play("hard", 1.4, -4.0)
	Fx.bump(0.4)
	ball.lunge = 0.0

func set_door():
	var at = $painting.position
	door = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = Vector3(2.48, 3.48, 0.38)
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = preload("res://tex/door.png")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	door.mesh = box
	door.material_override = mat
	add_child(door)
	door.position = at + Vector3(0, 0, 0.64)
	var knob = MeshInstance3D.new()
	var grip = BoxMesh.new()
	grip.size = Vector3(0.17, 0.22, 0.12)
	var brass = StandardMaterial3D.new()
	brass.albedo_color = Color("b38849")
	knob.mesh = grip
	knob.material_override = brass
	knob.position = Vector3(0.86, 0, 0.24)
	door.add_child(knob)
	wall = MeshInstance3D.new()
	var stone = BoxMesh.new()
	stone.size = Vector3(2.49, 3.49, 0.12)
	wall.mesh = stone
	wall.material_override = $stone/wall6.get_node("mesh").material_override
	add_child(wall)
	wall.position = at - Vector3(0, 0, 0.08)
	wall.hide()
	var paint = Sprite3D.new()
	paint.texture = mat.albedo_texture
	paint.pixel_size = 0.029
	paint.position.z = 0.012
	paint.shaded = true
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	$painting.add_child(paint)

func cue(n):
	if n != "door":
		return
	Talk.hold()
	cam.shot = $look_flat
	$look_flat.position = Vector3(24.2, 4.25, 4.5)
	$look_flat.look_at($painting.global_position + Vector3.UP * 0.25)
	$look_flat.fov = 39.0
	await wait(0.85)
	$anim.play("door_goes_flat")
	var t = create_tween()
	if not Set.reduce_motion:
		t.tween_property(door, "rotation:z", 0.025, 0.15)
		t.tween_property(door, "rotation:z", -0.018, 0.15)
		t.tween_property(door, "rotation:z", 0.0, 0.12)
	else:
		t.tween_interval(0.42)
	t.tween_property(door, "position:z", $painting.position.z, 0.33).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(door, "scale:z", 0.04, 0.33)
	t.tween_callback(door.hide)
	t.tween_callback(wall.show)
	t.parallel().tween_property($lamp4, "power", 0.0, 0.16)
	await t.finished
	var bulb = $lamp4.get_node("bulb").material_override
	bulb.emission_enabled = false
	bulb.albedo_color = Color("473820")
	await $anim.animation_finished
	cam.shot = null
	await wait(0.8)
	Talk.go()
