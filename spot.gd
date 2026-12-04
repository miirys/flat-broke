extends Area3D

@export_enum("exit", "save", "flat", "deep", "talk", "hint", "mutter", "cue", "stairs") var kind = "exit"
@export var word = ""
@export var lane = 0.0
@export var again = false
@export var is_flat = true

signal entered

var used = false

func _ready():
	body_entered.connect(in_it)
	body_exited.connect(out_of_it)

func out_of_it(o):
	if kind == "stairs" and o.is_in_group("helmet"):
		o.stairs -= 1

func in_it(o):
	if kind == "stairs" and o.is_in_group("helmet"):
		o.stairs += 1
		return
	if used or not o.is_in_group("helmet") or o.hp <= 0:
		return
	used = not again and not kind in ["flat", "deep"]
	entered.emit()
	var room = get_tree().get_first_node_in_group("room")
	match kind:
		"exit":
			room.finish()
		"save":
			room.safe = global_position
			room.safe_flat = is_flat
		"flat", "deep":
			if Dim.flat == (kind == "flat"):
				return
			var falls = room.falls
			Snd.play("click")
			tick()
			await get_tree().create_timer(0.28, false).timeout
			Snd.play("click", 1.15)
			tick()
			await get_tree().create_timer(0.28, false).timeout
			if o.hp <= 0 or falls != room.falls:
				return
			Dim.set_flat(kind == "flat", lane)
			if kind == "deep":
				room.cam.turn_to(o.target.global_position - o.global_position if is_instance_valid(o.target) else Vector3(signf(o.look.x + 0.01), 0, 0))
		"talk":
			Talk.say(word)
		"mutter":
			room.game.rimmy.mutter(word)
		"hint":
			room.game.hud.hint(word)

func tick():
	get_tree().call_group("lamps", "dip")
	get_tree().call_group("seam", "restart")
