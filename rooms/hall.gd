extends Room

# hints show up the first time youd need them

func start():
	await get_tree().create_timer(1.0, false).timeout
	game.hud.hint("click near something to hit it. you bounce off and can hit again", 6.0)
