extends Room

var started = false

@onready var auditor = $auditor
@onready var giant = $giant

func start():
	giant.hide()
	$meet.entered.connect(meet)
	Talk.cue.connect(cue)
	for b in [auditor, giant]:
		b.notice.connect(game.hud.hint)
		b.view.connect(turn)
	giant.hat_fell.connect(func(): safe = Vector3(0, 5.2, 0))

func cue(n):
	match n:
		"hat_lift", "giant_brace", "floor_taken":
			Snd.play("rumble", 0.7)
			Fx.bump(0.5)
		"stamp_return", "brim_drop":
			Snd.play("hard", 1.2)
		"brim_settle":
			Snd.play("bounce", 0.8)
		"giant_slide":
			Snd.play("rumble", 0.5)
			create_tween().tween_property(giant, "global_position:y", giant.global_position.y - 9.0, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func meet():
	ball.frozen = true
	cam.shot = $look
	await wait(0.8)
	Talk.here = ["auditor"]
	await Talk.say("auditor")
	started = true
	turn(false)
	safe = Vector3(-4, 1, 1)
	fight(auditor)

# big guys need the far camera, side view looks after itself
func turn(flat_now):
	cam.shot = null if flat_now else $wide
	cam.yaw = 0.0
	ball.wide_view = not flat_now

func fight(who):
	game.pike = who
	game.hud.boss(who)
	game.hud.goal("keep the floor" if who == giant else "get hanne back")
	Snd.music("pike2" if who == auditor else "pike3", 0.4)
	ball.frozen = false
	who.waiting = false

func again():
	if not started:
		return
	game.pike.again()
	safe_flat = game.pike == giant
	safe = Vector3(0, 1, 0) if safe_flat else Vector3(-4, 1, 1)
	turn(safe_flat)

func _on_auditor_half():
	ball.frozen = true
	await Talk.say("auditor_half")
	ball.frozen = false

func _on_auditor_beaten():
	ball.frozen = true
	Snd.cut()
	game.hud.boss(null)
	await wait(0.8)
	Talk.here = ["auditor"]
	await Talk.say("auditor_down")
	await Talk.say("giant")
	auditor.hide()
	giant.show()
	ball.put(Vector3(0, 1, 2))
	safe = Vector3(0, 1, 0)
	Dim.set_flat(true, lane, 0.9)
	turn(true)
	Snd.play("rumble", 0.6)
	Fx.bump(1.2)
	await wait(1.4)
	giant.again()
	fight(giant)

func _on_giant_half():
	ball.frozen = true
	await Talk.say("giant_half")
	ball.frozen = false

func _on_giant_beaten():
	ball.frozen = true
	Snd.cut()
	game.hud.boss(null)
	game.pike = null
	await wait(1.6)
	await Talk.say("giant_down")
	finish()
