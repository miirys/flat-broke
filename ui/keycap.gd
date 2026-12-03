extends Node2D

@export var action = "hit"
@export var right = false
@export var frame = 0:
	set(f):
		frame = f
		if is_node_ready():
			fit()

func _ready():
	Set.changed.connect(keys_changed)
	show_key()

func keys_changed(k):
	if k == "keys":
		show_key()

func show_key():
	$Letter.text = Set.cap(action)
	fit()

func fit():
	var w = $Letter.text.length() * 5 + 8
	var x = -w if right else -w / 2.0
	$Cap.region_rect = Rect2(frame * 13, 0, 13, 14)
	$Cap.position = Vector2(x, -7)
	$Cap.size = Vector2(w, 14)
	$Letter.position = Vector2(x + 5, -4 + frame)
