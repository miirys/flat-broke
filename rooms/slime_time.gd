extends Room

signal clicked

var waiting = false

func start():
	var rimmy = game.rimmy
	ball.frozen = true
	ball.vel = Vector3(0, -19, 0)
	cam.fall = 1.0
	rimmy.follow = false
	rimmy.show()
	rimmy.global_position = $slime_from.global_position
	rimmy.aim = rimmy.global_position
	while ball.global_position.y > -0.8:
		await get_tree().physics_frame
	$anim.play("thud")
	var t = create_tween()
	t.tween_property(cam, "fall", 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Fx.bits(ball.global_position, Color("3f4167"), 24, 8.0)
	await wait(1.1)
	cam.shot = $look
	await wait(3.0)
	cam.shot = null
	await wait(0.6)
	Snd.cut()
	Dim.set_flat(true, lane, 1.1)
	await wait(1.9)
	meet(rimmy)

func _unhandled_input(e):
	if waiting and e.is_action_pressed("hit") and not e.is_echo():
		waiting = false
		clicked.emit()

func meet(rimmy):
	$anim.play("meet")
	await $anim.animation_finished
	Snd.music("halls", 2.0)
	rimmy.aim = Vector3(ball.global_position.x + 3.5, rimmy.global_position.y, lane)
	var t = 0.0
	while abs(rimmy.global_position.x - rimmy.aim.x) > 0.5 and t < 12.0:
		var was = sin(rimmy.hop)
		await get_tree().process_frame
		t += get_process_delta_time()
		if was > 0.0 and sin(rimmy.hop) <= 0.0:
			Snd.play("slop", randf_range(0.9, 1.1), -6.0)
	rimmy.aim = rimmy.global_position
	game.hud.force = rimmy
	Snd.play("alert", 0.8, -6.0)
	waiting = true
	await clicked
	game.hud.force = null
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
	Snd.music("halls", 1.5)

# stops two pixels short of him. took ages
func go_at(rimmy):
	ball.set_physics_process(false)
	ball.look = Vector3.RIGHT
	ball.held = true
	var from = ball.global_position
	var x = rimmy.global_position.x - 1.2
	ball.squash_n = Vector3.RIGHT
	ball.squash = 0.3
	Snd.play("press")
	var t = create_tween()
	t.tween_property(ball, "global_position", from + Vector3(-0.5, 0.1, 0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await t.finished
	Snd.play("lunge")
	ball.lunge = 1.0
	t = create_tween()
	t.tween_property(ball, "global_position", Vector3(x, rimmy.global_position.y + 0.55, lane), 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	await wait(0.11)
	rimmy.feel("scared")
	await t.finished
	Snd.cut()
	Snd.play("hard", 1.4, -4.0)
	Fx.time_out(420)
	Fx.bump(0.9)
	ball.lunge = 0.0
	await wait(0.02)
	ball.held = false
	t = create_tween()
	t.tween_property(ball, "global_position:x", x - 0.25, 0.2)

func cue(n):
	if n != "door":
		return
	Talk.hold()
	cam.shot = $look_flat
	await wait(1.2)
	$anim.play("door_goes_flat")
	await $anim.animation_finished
	cam.shot = null
	await wait(0.6)
	Talk.go()
