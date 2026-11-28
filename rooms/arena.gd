extends Room

var started = false

@onready var pike = $pike

func start():
	game.pike = pike
	$bars.hide()
	$bars.collision_layer = 0
	$meet.entered.connect(meet)
	Talk.cue.connect(cue)
	pike.notice.connect(game.hud.hint)

func cue(n):
	if n == "broom_away":
		Snd.play("scrape", 1.2)

func meet():
	ball.frozen = true
	$bars.shut()
	cam.shot = $look
	await wait(0.8)
	Talk.here = ["pike"]
	await Talk.say("pike")
	cam.shot = null
	started = true
	safe = $fight.global_position
	game.hud.boss(pike)
	game.hud.goal("make pike lose")
	Snd.music("pike2", 0.3)
	await wait(0.5)
	ball.frozen = false
	pike.waiting = false

var halfway = false

func again():
	if not started or pike.hp <= 0:
		return
	pike.again()
	safe_flat = not halfway
	if halfway:
		# second half is a checkpoint, nobody wants the first half twice
		pike.hp = roundi(pike.full * 0.5)
		pike.phase = 1
		pike.change_phase()
		pike.waiting = false
		cam.yaw = -PI / 2
	Snd.music("pike3" if halfway else "pike2", 0.3)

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
	halfway = true
	safe_flat = false
	cam.yaw = -PI / 2
	ball.put($fight.global_position)
	pike.global_position = pike.home
	Dim.set_flat(false, 0.0, 1.2)
	await wait(1.4)
	cam.shot = null
	await wait(0.6)
	ball.frozen = false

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
