extends Area3D

# counts as a foe so you can lunge at it

var vel = Vector3.ZERO
var boss = null
var girth = 0.35
var mine = false
var t = 0.0
var left = 2
var ball

func _ready():
	ball = get_tree().get_first_node_in_group("helmet")

func middle():
	return global_position

func can_hit():
	return not mine and t > 0.15

func open_now():
	return ball.global_position.distance_to(global_position) < 4.0

func shocked(_who):
	pop()

func whacked(who):
	take(who)

func take(_who):
	mine = true
	remove_from_group("foes")
	Snd.play("parry")
	var to = -vel
	if is_instance_valid(boss):
		to = boss.middle() - global_position
	vel = to.normalized() * 20.0
	return "parry"

func _on_body_entered(o):
	if is_queued_for_deletion() or t < 0.05:
		return
	if o == ball:
		if not mine:
			ball.hurt(14, global_position)
			pop()
	elif o is Bones:
		if mine:
			o.lose(ball, 34, true)
			Snd.play("hard")
			pop()
	else:
		ricochet()

func ricochet():
	if left <= 0 or mine:
		pop()
		return
	left -= 1
	Snd.play("click", 0.8, -6.0)
	var q = PhysicsRayQueryParameters3D.create(global_position - vel.normalized(), global_position + vel.normalized(), 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		vel = vel.bounce(hit.normal)
		global_position = hit.position + hit.normal * 0.4
	else:
		vel = -vel

func pop():
	Fx.bits(global_position, Color("b26eff"), 10, 5.0)
	queue_free()

func _physics_process(dt):
	t += dt
	if Dim.flat:
		vel.z = (Dim.lane - global_position.z) * 6.0
	global_position += vel * dt
	if t > 5.0:
		queue_free()
