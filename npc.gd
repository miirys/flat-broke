extends Node3D

@export var does = "Idle"
@export var look_at_ball = false

var step = 0.0
var anim: AnimationPlayer
var ball

func _ready():
	ball = get_tree().get_first_node_in_group("helmet")
	anim = find_child("AnimationPlayer", true, false)
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	do(does)

func do(n):
	anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	anim.play(n, 0.3)

func _process(dt):
	step += dt
	if step >= 0.1 * Dim.k:
		anim.advance(step)
		step = 0.0
	if look_at_ball:
		var d = ball.global_position - global_position
		rotation.y = lerp_angle(rotation.y, clamp(atan2(d.x, d.z), -1.2, 1.2), 1.0 - exp(-4.0 * dt))
