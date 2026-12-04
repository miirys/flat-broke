extends Node3D

@export var cable = 1.6
@export var power = 2.6
@export var far = 6.4
@export var spare = false

var t = randf() * 20.0
var dying = 0.0
var dip_t = 0.0
var out = false
var fresh = true
var hang

func _ready():
	$wire.mesh = $wire.mesh.duplicate()
	$wire.mesh.size.y = cable
	$wire.position.y = cable / 2.0 + 0.3
	$light.omni_range = far
	add_to_group("lamps")
	hang = position

func _process(dt):
	t += dt
	if not Set.reduce_motion:
		rotation.z = sin(t * 0.9) * 0.03
		var top = Vector3.UP * (cable + 0.3)
		position = hang + top - basis * top
	elif rotation.z != 0.0:
		rotation.z = 0.0
		position = hang
	if spare and not out:
		low_mana()
	fresh = false
	if out:
		return
	var f = 1.0
	if not Set.reduce_motion:
		f += sin(t * 3.1) * 0.05 + sin(t * 17.0) * 0.03
		if fmod(t, 11.0) < 0.5 and int(t * 22.0) % 3 == 0:
			f = 0.25
	if dying > 0.0:
		if Set.reduce_motion:
			f *= 0.45
		elif int(t * 14.0) % 4 != 0:
			f *= 0.3
	if dip_t > 0.0:
		dip_t -= dt
		f *= 0.5 if Set.reduce_motion else 0.15
	$light.light_energy = power * f
	$bulb.material_override.emission_energy_multiplier = f

func dip():
	dip_t = 0.09

func low_mana():
	var room = get_tree().get_first_node_in_group("room")
	if room and room.game and room.game.mana <= 1:
		go_out()

func go_out():
	out = true
	if not fresh:
		Snd.play("click", 0.7)
	$light.light_energy = 0.0
	$bulb.material_override.emission_energy_multiplier = 0.0
	$bulb.material_override.albedo_color = Color("45202a")
