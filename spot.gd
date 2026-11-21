extends Area3D

# walk in, something happens

@export_enum("exit", "save", "flat", "deep", "talk", "hint", "mutter", "cue") var kind = "exit"
@export var word = ""
@export var lane = 0.0
@export var again = false

signal entered

var used = false

func _ready():
	body_entered.connect(in_it)

func in_it(o):
	if used or not o.is_in_group("helmet") or o.hp <= 0:
		return
	used = not again
	entered.emit()
	var room = get_tree().get_first_node_in_group("room")
	match kind:
		"exit":
			room.finish()
		"save":
			room.safe = global_position
		"flat", "deep":
			if Dim.flat == (kind == "flat"):
				return
			Snd.play("click")
			await get_tree().create_timer(0.28, false).timeout
			Snd.play("click", 1.15)
			await get_tree().create_timer(0.28, false).timeout
			Dim.set_flat(kind == "flat", lane)
		"talk":
			Talk.say(word)
		"mutter":
			room.game.marl.mutter(word)
		"hint":
			room.game.hud.hint(word)
