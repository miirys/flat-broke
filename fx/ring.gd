extends Node3D

var size = 3.0

func start(color, big):
	size = big
	$ring.material_override.albedo_color = color
	$anim.play("grow")

func _process(_dt):
	$ring.scale = Vector3(1, 0.4, 1) * size * $grow.position.x
