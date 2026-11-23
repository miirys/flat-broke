extends Room

# cosy bit. ida doesnt fight

func start():
	$meet.entered.connect(sit)

func sit():
	ball.frozen = true
	cam.shot = $look
	game.rimmy.follow = false
	game.rimmy.aim = $rimmy_sits.global_position
	Talk.here = ["ida"]
	await Talk.say("ida")
	game.rimmy.follow = true
	cam.shot = null
	ball.frozen = false
	$door.open()
	game.hud.goal("down to the arena")
