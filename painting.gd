extends MeshInstance3D

# left middle right. only if its one that looks at you
@export var looks: Array[Texture2D] = []

var ball

func _ready():
	ball = get_tree().get_first_node_in_group("helmet")
	set_process(looks.size() > 2)

func _process(_dt):
	var x = ball.global_position.x - global_position.x
	var i = 1
	if x < -1.5:
		i = 0
	elif x > 1.5:
		i = 2
	material_override.albedo_texture = looks[i]
