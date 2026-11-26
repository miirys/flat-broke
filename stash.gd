extends Area3D

# petty cash somebody hid from the auditor. gives the dungeon a bit back

@export var line = ""

func _ready():
	body_entered.connect(found)

func found(o):
	if not o.is_in_group("helmet"):
		return
	var game = get_tree().current_scene
	game.mana = mini(99, game.mana + 2)
	Fx.star(global_position, 2.4)
	Fx.bits(global_position, Color("e0a63f"), 10, 4.0)
	Snd.play("crystal", 1.1)
	game.hud.hint("petty cash / +2% mana")
	if not line.is_empty() and game.rimmy.visible:
		game.rimmy.mutter(line)
	queue_free()
