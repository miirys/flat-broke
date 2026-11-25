extends Room

# the 8 bit bit. its its own little game in a box

@onready var cellar = $cellar

func start():
	ball.set_physics_process(false)
	ball.hide()
	game.rimmy.hide()
	game.hud.hide()
	cellar.done.connect(leave)
	cellar.died.connect(lost)
	cellar.enter(game)

func lost():
	game.mana = max(1, game.mana - 3)
	game.get_node("return_by_death").deaths += 1
	Snd.play("pulled_back", 1.0, 2.0)

func leave():
	ball.set_physics_process(true)
	ball.show()
	game.rimmy.show()
	game.hud.show()
	finish()
