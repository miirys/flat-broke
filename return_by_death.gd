extends Node

# you know the one

var deaths = 0

@onready var game = get_parent()

func go():
	deaths += 1
	game.mana = max(1, game.mana - 3)
	var room = game.room
	var was = Snd.now
	Snd.cut()
	Snd.play("death", 1.0, 3.0)
	game.cam.shot = null
	await game.hud.fade(1.0, 1.7).finished
	await get_tree().create_timer(1.3).timeout
	game.env.ambient_light_energy = room.dim_light * game.gloom()
	room.again()
	game.ball.hp = 100
	game.ball.put(room.safe)
	game.ball.ghost = 1.5
	game.cam.snap()
	game.marl.global_position = room.safe
	game.hud.fade(0.0, 0.25)
	Snd.play("back", 1.0, -4.0)
	Snd.music(was, 2.5)
	if deaths == 1:
		await Talk.say("first_death")
	elif deaths < 5:
		game.hud.hint("return paid. 3% mana")
	else:
		game.hud.hint("return paid. 3% mana. skill issue")
	game.ball.frozen = false
