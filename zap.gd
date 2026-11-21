extends Area3D

# counts as a foe so the helmet can lunge at it

var vel = Vector3.ZERO
var owner_foe = null
var girth = 0.35
var mine = false
var t = 0.0
var ball

func _ready():
	add_to_group("foes")
	ball = get_tree().get_first_node_in_group("helmet")
	body_entered.connect(bump)

func middle():
	return global_position

func can_hit():
	return not mine and t > 0.15 and not is_queued_for_deletion()

func open_now():
	return ball.global_position.distance_to(global_position) < 4.0

func shocked(_who):
	pop()

func take(_who):
	mine = true
	remove_from_group("foes")
	Snd.play("parry")
	var to = -vel
	if is_instance_valid(owner_foe):
		to = owner_foe.middle() - global_position
	vel = to.normalized() * 20.0
	Fx.number(global_position, "return to sender", Color("7de3e8"), 0.8)
	return "parry"

func bump(o):
	if is_queued_for_deletion():
		return
	if o == ball:
		if not mine:
			ball.hurt(14, global_position)
			pop()
	elif o is Bones:
		if mine:
			o.lose(ball, 36, true)
			Snd.play("hard")
			pop()
	elif t > 0.1:
		pop()

func pop():
	Fx.bits(global_position, Color("c58cff"), 10, 5.0)
	queue_free()

func _physics_process(dt):
	t += dt
	if Dim.flat:
		vel.z = (Dim.lane - global_position.z) * 6.0
	global_position += vel * dt
	$ball.rotation += Vector3(6, 9, 0) * dt
	$ball.scale = Vector3.ONE * (1.0 + sin(t * 22.0) * 0.14)
	if t > 5.0:
		queue_free()
