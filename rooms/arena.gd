extends Room

var started = false

@onready var pike = $pike

func start():
	game.pike = pike
	pike.half.connect(half)
	pike.beaten.connect(beaten)
	$meet.entered.connect(meet)

func wait(s):
	await get_tree().create_timer(s, false).timeout

func meet():
	ball.frozen = true
	cam.shot = $look
	await wait(0.8)
	Talk.here = ["pike"]
	await Talk.say("pike")
	cam.shot = null
	fight()

func fight():
	started = true
	safe = $spawn.global_position
	game.hud.boss(pike)
	game.hud.goal("make pike lose")
	Snd.music("pike2", 0.3)
	await wait(0.5)
	ball.frozen = false
	pike.waiting = false
	game.hud.hint("hit him when he flashes, or when he runs into the wall", 5.0)

func again():
	if not started:
		return
	pike.global_position = pike.home
	pike.waiting = false
	pike.hp = pike.full if not pike.deep else int(pike.full / 2.0)
	pike.open = false
	pike.go(pike.CHASE)
	Snd.now = ""

func half():
	ball.frozen = true
	await wait(0.4)
	Snd.play("click")
	await wait(0.3)
	Snd.play("click", 1.15)
	await wait(0.3)
	cam.shot = $look
	Talk.here = ["pike"]
	await Talk.say("pike_half")
	pike.deep = true
	pike.speed = 3.6
	Snd.music("pike3", 0.6)
	cam.yaw = -PI / 2
	ball.put(Vector3(-9, 2, 0))
	pike.global_position = Vector3(8, 0.1, 0)
	Dim.set_flat(false, 0.0, 1.0)
	Fx.bump(1.0)
	await wait(0.6)
	cam.shot = null
	await wait(0.7)
	ball.frozen = false
	ball.ghost = 1.0
	pike.go(pike.CHASE)
	pike.waiting = false
	game.hud.hint("room to dodge now", 3.0)

func beaten():
	ball.frozen = true
	Snd.cut()
	Fx.time_out(400)
	Fx.star(pike.middle(), 5.0)
	Snd.play("hard", 0.6)
	pike.play("Hit_B", 0.05, 0.4)
	await wait(1.2)
	pike.play("Sit_Floor_Idle", 0.5)
	Snd.play("win")
	cam.shot = $look
	game.hud.boss(null)
	game.pike = null
	$cell.show()
	var t = create_tween()
	t.tween_property($cell, "position", $cell.position + Vector3(-5, 0, 0), 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property($cell, "rotation:z", 9.0, 1.6)
	await wait(1.0)
	Snd.music("rest", 2.0)
	Talk.here = ["pike"]
	await Talk.say("pike_down")
	finish()
