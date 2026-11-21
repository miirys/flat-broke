extends Room

# cosy bit. ida doesnt fight

func start():
	$meet.entered.connect(sit)

func sit():
	ball.frozen = true
	cam.shot = $look
	game.marl.follow = false
	game.marl.aim = $marl_sits.global_position
	game.marl.ball = ball
	Talk.cue.connect(cue)
	Talk.here = ["ida"]
	await Talk.say("ida")
	Talk.cue.disconnect(cue)
	game.marl.follow = true
	cam.shot = null
	ball.frozen = false
	$gate.open()
	game.hud.goal("down to the arena")

func cue(_n):
	Snd.play("click")
	await get_tree().create_timer(0.35, false).timeout
	Snd.play("click", 1.15)
