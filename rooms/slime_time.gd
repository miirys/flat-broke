extends Room

signal clicked

var waiting = false
var slow = false
var focus_k = 0.0
var punch = false
var light_at = 0.0
var sun_at = 0.0
var lights = {}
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
	door = $door
	wall = $plug
	wall.material_override = $stone/wall6.get_node("mesh").material_override
	while ball.global_position.y > 0.6:
		await get_tree().physics_frame
	$anim.play("thud")
	var t = create_tween()
	t.tween_property(cam, "fall", 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Fx.bits(ball.global_position, Color("3f4167"), 24, 8.0)
	await t.finished
	cam.shot = $look
	await wait(1.2)
	$anim.play("door_open")
	await wait(0.45)
	rimmy.show()
	rimmy.land()
	rimmy.careful = true
	rimmy.pace = 2.8
	# has to be well out of the door swing or it shuts thru him
	await hop_to(rimmy, Vector3(26.5, 0, -0.6))
	while rimmy.hop > 0.0:
		await get_tree().process_frame
	await wait(0.35)
	$anim.play("door_shut")
	await wait(0.3)
	rimmy.pace = 3.6
	rimmy.aim = Vector3(ball.global_position.x + 3.5, 0, lane)
	await wait(0.45)
	cam.shot = null
	while cam.shot_k > 0.0:
		await get_tree().process_frame
	rimmy.global_position.x = minf(rimmy.global_position.x, ball.global_position.x + 11.0)
	rimmy.land()
	Dim.set_flat(true, lane, 0.9)
	meet(rimmy)

func hop_to(rimmy, to):
	rimmy.aim = Vector3(to.x, rimmy.global_position.y, to.z)
	while Vector2(rimmy.global_position.x - to.x, rimmy.global_position.z - to.z).length() > 0.45:
		var was = sin(rimmy.hop)
		await get_tree().process_frame
		if was > 0.0 and sin(rimmy.hop) <= 0.0:
			Snd.play("slop", randf_range(0.9, 1.1), -6.0)

func _input(e):
	if waiting and not e.is_echo() and e.is_action_pressed("hit"):
		get_viewport().set_input_as_handled()
		waiting = false
		clicked.emit()

func meet(rimmy):
	Snd.music("halls", 2.0)
	rimmy.show()
	await hop_to(rimmy, Vector3(ball.global_position.x + 3.5, 0, lane))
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
	game.hud.force = rimmy
	waiting = true
	await clicked
	game.hud.force = null
	punch = not Set.reduce_motion
	t.kill()
	t = create_tween().set_ignore_time_scale()
	t.tween_method(focus, focus_k, 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(stop_slow)
	await go_at(rimmy)
	Talk.cue.connect(cue)
	await Talk.say("landing")
	Talk.cue.disconnect(cue)
	rimmy.feel("")
	rimmy.careful = false
	rimmy.follow = true
	ball.set_physics_process(true)
	ball.vel = Vector3(-2, 6, 0)
	ball.frozen = false
	safe = Vector3(8, 1, lane)
	safe_flat = true

func focus(k):
	focus_k = k
	Engine.time_scale = lerpf(1.0, 0.15, k)
	if not punch:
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
	game.rimmy.careful = false
	punch = false
	if slow:
		stop_slow()
		game.get_node("sun").light_energy = sun_at
		game.rimmy.pic.tint = Color.WHITE
	if Talk.held and Talk.cue.is_connected(cue):
		Talk.go()

func go_at(rimmy):
	ball.look = Vector3.RIGHT
	ball.vel = Vector3.ZERO
	var from = ball.global_position
	var to = Vector3(rimmy.global_position.x - 1.2, from.y, lane)
	var t = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if Set.reduce_motion:
		Snd.play("lunge")
		rimmy.feel("scared")
		t.tween_method(ball.slide_to, from, to, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		ball.squash_n = Vector3.RIGHT
		ball.wind = 1.0
		Snd.play("scrape", 1.3, -6.0)
		var back = from + Vector3(-0.4, 0.03, 0)
		var held = back + Vector3(-0.06, 0, 0)
		# same speed where they meet so it doesnt jerk
		var mid = held.lerp(to, 0.2 / 0.38)
		t.tween_method(ball.slide_to, from, back, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_method(ball.slide_to, back, held, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_callback(lunge_now)
		t.tween_method(ball.slide_to, held, mid, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(skid)
		t.tween_method(ball.slide_to, mid, to, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await t.finished
	ball.lunge = 0.0
	ball.wind = 0.0

func lunge_now():
	Snd.play("lunge")
	game.rimmy.feel("scared")
	ball.wind = 0.0
	ball.lunge = 1.0

func skid():
	ball.lunge = 0.0
	ball.squash_n = Vector3.RIGHT
	ball.squash = 0.34
	ball.squash_v = 0.0
	Snd.play("scrape", 1.1, -2.0)
	Fx.bits(ball.global_position + Vector3.DOWN * 0.5, Color("6b625a"), 6, 3.0)
	if not punch:
		Fx.bump(0.15)
		return
	Fx.time_out(120)
	Fx.bump(0.4)
	Fx.bits(ball.global_position + Vector3(0.6, -0.4, 0), Color("6b625a"), 8, 5.0)
	var rimmy = game.rimmy
	rimmy.pic.squish = Vector2(0.72, 1.3)
	var t = create_tween().set_ignore_time_scale()
	t.tween_interval(0.12)
	t.tween_property(rimmy.pic, "squish", Vector2.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(cam, "close", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(set.bind("punch", false))
	for lamp in lights:
		var flick = create_tween().set_ignore_time_scale()
		flick.tween_property(lamp, "power", lights[lamp] * 0.4, 0.05)
		flick.tween_property(lamp, "power", lights[lamp], 0.3)

func cue(n):
	if n != "door":
		return
	Talk.hold()
	# flat cam into a shot breaks, 3d first
	Dim.set_flat(false, lane, 0.6)
	await wait(0.65)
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
	while cam.shot_k > 0.0:
		await get_tree().process_frame
	Dim.set_flat(true, lane, 0.6)
	await wait(0.8)
	Talk.go()
