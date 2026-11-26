extends Node3D

func _ready():
	if Set.reduce_motion:
		$anim.stop()

func circle(radius):
	$ring.scale = Vector3(radius, 1, radius)
	$strip.hide()
	$near.visible = Dim.flat
	$far.visible = Dim.flat
	$near.position.x = -radius
	$far.position.x = radius

func line(from, to, width):
	var d = to - from
	global_position = (from + to) / 2 + Vector3.UP * 0.055
	rotation.y = atan2(d.x, d.z)
	$ring.hide()
	$strip.scale = Vector3(width * 2.0, 0.09 if Dim.flat else 0.016, d.length() + width * 2.0)

func safe():
	$strip.material_override = $strip.mesh.material.duplicate()
	$strip.material_override.albedo_color = Color("7fd4ff")

func beam():
	$anim.stop()
	$strip.material_override = $strip.mesh.material.duplicate()
	$strip.material_override.albedo_color = Color("d8484a")
	$strip.transparency = 0.15
	$strip.position.y = 0.63
	$strip.scale.y = 0.23
