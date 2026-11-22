extends Node3D

@export var cable = 1.6
@export var power = 2.6
@export var far = 7.5

var t = randf() * 20.0
var dying = 0.0

func _ready():
	$wire.mesh = $wire.mesh.duplicate()
	$wire.mesh.size.y = cable
	$wire.position.y = cable / 2.0 + 0.3
	$light.omni_range = far
	add_to_group("lamps")

func _process(dt):
	t += dt
	var f = 1.0 + sin(t * 3.1) * 0.05 + sin(t * 17.0) * 0.03
	# now and then one of them nearly goes
	if fmod(t, 11.0) < 0.5 and int(t * 22.0) % 3 == 0:
		f = 0.25
	if dying > 0.0:
		f *= 0.3 + 0.7 * float(int(t * 14.0) % 4 == 0)
	$light.light_energy = power * f
	$bulb.material_override.emission_energy_multiplier = f
	rotation.z = sin(t * 0.9) * 0.03
