extends StaticBody3D

# opens when everyone in the list is dead

@export var who: Array[NodePath] = []

var left = 0

func _ready():
	for p in who:
		var f = get_node(p)
		left += 1
		f.fell.connect(one_down)

func one_down():
	left -= 1
	if left <= 0:
		open()

func open():
	Snd.play("gate")
	Fx.bump(0.3)
	set_deferred("collision_layer", 0)
	var t = create_tween()
	t.tween_property(self, "position:y", position.y - 4.2, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
