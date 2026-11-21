extends Room

signal clicked

var waiting = false

func start():
	var marl = game.marl
	ball.frozen = true
	ball.vel = Vector3(0, -19, 0)
	cam.fall = 1.0
	marl.follow = false
	marl.show()
	marl.global_position = $marl_from.global_position
	marl.aim = marl.global_position
	$painting.hide()
	while ball.global_position.y > 1.0:
		await get_tree().physics_frame
	Snd.play("clang", 0.7)
	Snd.play("hard", 0.6)
	Fx.bump(1.2)
	Fx.bits(ball.global_position, Color("b9a98c"), 24, 8.0)
	var t = create_tween()
	t.tween_property(cam, "fall", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await wait(0.9)
	cam.shot = $look
	await wait(2.6)
	cam.shot = null
	await wait(0.5)
	Snd.cut()
	Dim.set_flat(true, lane, 0.9)
	await wait(1.5)
	meet(marl)

func _unhandled_input(e):
	if waiting and e.is_action_pressed("hit") and not e.is_echo():
		waiting = false
		clicked.emit()

func wait(s):
	await get_tree().create_timer(s, false).timeout

func meet(marl):
	Snd.play("meet", 1.0, 2.0)
	for i in 6:
		$blink/white.visible = i % 2 == 0
		await wait(0.1)
	$blink/white.hide()
	Snd.music("halls", 2.0)
	marl.follow = false
	marl.aim = Vector3(ball.global_position.x + 4.2, 0, lane)
	var stuck_for = 0.0
	while abs(marl.global_position.x - marl.aim.x) > 0.6 and stuck_for < 9.0:
		var was = sin(marl.hop)
		await get_tree().process_frame
		stuck_for += get_process_delta_time()
		if was > 0.0 and sin(marl.hop) <= 0.0:
			Snd.play("slop", randf_range(0.9, 1.1), -6.0)
	game.hud.force = marl
	Snd.play("alert", 0.8, -6.0)
	waiting = true
	await clicked
	game.hud.force = null
	game.hud.tag.hide()
	ball.set_physics_process(false)
	ball.flip = TAU
	Snd.play("lunge")
	var to = marl.global_position + Vector3(-1.25, 0.75, 0)
	var t = create_tween()
	t.tween_property(ball, "global_position", to, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(0.26)
	marl.mood("scared")
	Snd.cut()
	Snd.play("alert", 1.3)
	Fx.time_out(260)
	await t.finished
	await wait(0.15)
	Talk.cue.connect(cue)
	await Talk.say("landing")
	Talk.cue.disconnect(cue)
	safe = Vector3(-2, 1, lane)
	safe_flat = true
	marl.mood("ok")
	marl.follow = true
	ball.set_physics_process(true)
	ball.vel = Vector3(-2, 6, 0)
	ball.frozen = false
	Snd.music("halls", 1.5)
	game.hud.hint("hold space while falling, let go as you land", 7.0)

func cue(n):
	if n != "door":
		return
	Talk.hold()
	cam.shot = $look_flat
	await wait(1.1)
	Snd.play("flat")
	$painting.show()
	$rain.hide()
	Fx.bump(0.3)
	await wait(1.0)
	cam.shot = null
	await wait(0.5)
	Talk.go()
