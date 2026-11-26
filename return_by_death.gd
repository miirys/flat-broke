extends Node

# you know the one

const LINES = ["that dents staying", "ow", "again?? ok", "it was close tho", "bro", "ur getting there", "skill issue ngl"]

var deaths = 0

@onready var game = get_parent()

func go():
	deaths += 1
	game.mana = max(1, game.mana - 3)
	var room = game.room
	var was = Snd.now
	Snd.cut()
	Snd.play("pulled_deep" if game.hud.foe else "pulled_back", 1.0, 3.0)
	game.cam.shot = null
	await game.hud.fade(1.0, 0.9).finished
	await get_tree().create_timer(0.5).timeout
	await game.hud.menu.dead(LINES[mini(deaths, LINES.size()) - 1])
	game.env.ambient_light_energy = room.light * game.gloom()
	room.again()
	game.ball.hp = 100
	room.go_back()
	game.ball.ghost = 1.5
	game.cam.snap()
	game.rimmy.global_position = room.safe
	game.hud.fade(0.0, 0.25)
	Snd.play("pulled_quick", 1.0, -2.0)
	if Snd.now == "":
		Snd.music(was, 2.5)
	if deaths == 1:
		await Talk.say("first_death")
	else:
		game.hud.hint("minus 3% mana")
	game.ball.frozen = false
