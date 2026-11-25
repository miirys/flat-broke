extends Room

var started = false

@onready var auditor = $auditor
@onready var giant = $giant

func _on_meet():
	ball.frozen = true
	cam.shot = $look
	await wait(0.8)
	Talk.here = ["auditor"]
	await Talk.say("auditor")
	cam.shot = null
	started = true
	fight(auditor)

func fight(who):
	game.pike = who
	game.hud.boss(who)
	Snd.music("pike2" if who == auditor else "pike3", 0.4)
	ball.frozen = false
	who.waiting = false

func again():
	if not started:
		return
	game.pike.again()

func _on_auditor_view(flat_now):
	Dim.set_flat(flat_now, lane, 0.9)
	safe_flat = flat_now

func _on_auditor_half():
	ball.frozen = true
	await Talk.say("auditor_half")
	ball.frozen = false
	auditor.waiting = false

func _on_auditor_beaten():
	ball.frozen = true
	Snd.cut()
	await wait(0.8)
	await Talk.say("auditor_down")
	await Talk.say("giant")
	giant.show()
	Snd.play("rumble", 0.6)
	Fx.bump(1.2)
	await wait(1.4)
	fight(giant)

func _on_giant_half():
	ball.frozen = true
	await Talk.say("giant_half")
	ball.frozen = false
	giant.waiting = false

func _on_giant_beaten():
	ball.frozen = true
	Snd.cut()
	game.hud.boss(null)
	game.pike = null
	await wait(1.6)
	await Talk.say("giant_down")
	finish()
