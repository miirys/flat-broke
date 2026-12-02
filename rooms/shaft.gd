extends Room

# the drop

var falling = false
var rocking = 0.0

func start():
	ball.set_physics_process(false)
	ball.frozen = true
	ball.vel = Vector3.ZERO
	cam.fall = 1.0
	Talk.cue.connect(cue)

func begin():
	Talk.say("intro")

func cue(n):
	match n:
		"shaft_voice":
			game.hud.fade(1.0, 0.2)
		"shaft_drop":
			drop_in()
		"shaft_rock":
			ball.set_physics_process(true)
		"shaft_fall":
			give_way()

func drop_in():
	Talk.hold()
	ball.global_position = $spawn.global_position + Vector3(-1.5, 5.0, 0)
	game.hud.fade(1.0, 0.0)
	Snd.play("clang", 0.8)
	await wait(0.9)
	game.hud.fade(0.0, 0.6)
	var t = create_tween()
	t.tween_property(ball, "global_position", $spawn.global_position, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(Snd.play.bind("hard", 0.9))
	t.tween_callback(Fx.bump.bind(0.3))
	await t.finished
	await wait(0.7)
	Talk.go()

func give_way():
	while Talk.open:
		await get_tree().process_frame
	ball.frozen = false
	game.hud.hint("(move)", 3.0)
	var tired = get_tree().create_timer(10.0, false)
	while rocking < 1.5 and tired.time_left > 0.0:
		await get_tree().process_frame
	await wait(0.4)
	Snd.play("chain")
	Fx.bump(0.4)
	await wait(0.7)
	Snd.play("gate", 0.8)
	for n in ["tray", "tray_side", "tray_side2"]:
		var p = $stone.get_node(n)
		p.get_node("shape").disabled = true
		var t = create_tween()
		t.tween_property(p, "position:y", -30.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(p.queue_free)
	await wait(0.15)
	falling = true
	ball.set_physics_process(true)
	ball.frozen = false
	ball.ground = 9.0

func _physics_process(dt):
	if not falling and not ball.frozen:
		ball.vel.z = 0.0
		ball.global_position.z = 0.0
		if ball.steer().length() > 0.3:
			rocking += dt
	if falling:
		var top = lerp(-12.0, -22.0, clamp(-ball.global_position.y / 90.0, 0.0, 1.0))
		ball.vel.y = max(ball.vel.y, top)

func _on_chain():
	Snd.play("chain", 0.7)
	game.hud.hint("(move)", 3.0)

func _on_hand():
	$hand.reach()

func _on_dark():
	Snd.music("", 0.6)
	for l in get_tree().get_nodes_in_group("lamps"):
		l.dying = 1.0
	Snd.play("rumble", 0.7)

func _on_end():
	falling = false
	over = true
	game.load_room(1)
