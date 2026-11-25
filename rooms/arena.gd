extends Room

var started = false

@onready var pike = $pike

func start():
	game.pike = pike

func _on_meet():
	ball.frozen = true
	cam.shot = $look
	await wait(0.8)
	Talk.here = ["pike"]
	await Talk.say("pike")
	cam.shot = null
	started = true
	safe = $spawn.global_position
	game.hud.boss(pike)
	game.hud.goal("make pike lose")
	Snd.music("pike2", 0.3)
	await wait(0.5)
	ball.frozen = false
	pike.waiting = false

func again():
	if started:
		pike.again()
		Snd.now = ""

func _on_half():
	ball.frozen = true
	await wait(0.4)
	Snd.play("click")
	await wait(0.3)
	Snd.play("click", 1.15)
	cam.shot = $look
	Talk.here = ["pike"]
	await Talk.say("pike_half")
	Snd.music("pike3", 0.6)
	cam.yaw = -PI / 2
	ball.put(Vector3(-8, 2, 0))
	pike.deep = true
	Dim.set_flat(false, 0.0, 1.2)
	safe_flat = false
	await wait(1.4)
	cam.shot = null
	await wait(0.6)
	ball.frozen = false
	pike.waiting = false

func _on_beaten():
	ball.frozen = true
	Snd.cut()
	Fx.time_out(400)
	Fx.star(pike.middle(), 5.0)
	await wait(1.4)
	Snd.play("win")
	game.hud.boss(null)
	game.pike = null
	Snd.music("rest", 2.0)
	Talk.here = ["pike"]
	await Talk.say("pike_down")
	finish()
