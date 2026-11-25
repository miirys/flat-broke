extends Room

# the drop

var falling = false

func start():
	ball.set_physics_process(false)
	ball.frozen = true
	ball.vel = Vector3.ZERO
	cam.fall = 1.0

func begin():
	await Talk.say("intro")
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

func _physics_process(_dt):
	if falling:
		# steady at first then it gets away from you
		var top = lerp(-12.0, -22.0, clamp(-ball.global_position.y / 90.0, 0.0, 1.0))
		ball.vel.y = max(ball.vel.y, top)

func _on_chain():
	Snd.play("chain", 0.7)
	game.hud.hint("wasd", 3.0)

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
