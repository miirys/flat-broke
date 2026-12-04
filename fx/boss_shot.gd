extends Node3D

var vel = Vector3.ZERO
var girth = 0.38
var boss
var ball
var kind = ""
var age = 0.0
var damage = 0
var bounty = 0
var mine = false
var coming_back = false

func start(owner_boss, style, v, n, counter):
	boss = owner_boss
	ball = boss.ball
	kind = style
	vel = v
	damage = n
	bounty = counter
	$pic.play(kind)
	if kind == "stamp":
		$pic.pixel_size = 0.034
		if Set.reduce_motion:
			$pic.speed_scale = 0.0
	if bounty > 0:
		add_to_group("foes")
		if kind != "stamp":
			Snd.play("click", 1.2, -6.0)

func middle():
	return global_position

func can_hit():
	return bounty > 0 and not mine and age >= 0.12 and not is_queued_for_deletion()

func open_now():
	return can_hit()

func take(_who):
	if not can_hit():
		return "block"
	mine = true
	if kind == "stamp":
		$pic.play("stamp_back")
	else:
		$pic.modulate = Color("7fd4ff")
	Snd.play("parry")
	return "parry"

func whacked(who):
	take(who)

func shocked(who):
	take(who)

func _physics_process(dt):
	if is_queued_for_deletion() or not is_instance_valid(boss):
		queue_free()
		return
	if ball.frozen:
		return
	var was = age
	age += dt
	if kind == "stamp" and bounty > 0 and was < 0.12 and age >= 0.12:
		$pic.play("stamp_open")
		Snd.play("click", 1.35, -6.0)
	if kind == "stamp" and bounty > 0 and not mine and was < 0.24 and age >= 0.24:
		$pic.play("stamp_fly")
	if mine or coming_back:
		vel = global_position.direction_to(boss.middle()) * (22.0 if mine else 13.0)
	elif kind == "axe" and age >= 0.75:
		coming_back = true
	elif kind == "coin":
		vel.y -= 16.0 * dt
		if global_position.y < 0.45 and vel.y < 0.0:
			global_position.y = 0.45
			vel.y = maxf(3.0, -vel.y * 0.8)
	var from = global_position
	var to = from + vel * dt
	var wall = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if wall:
		if kind == "axe" and not coming_back and not mine:
			coming_back = true
		else:
			if kind == "stamp" and not mine and wall.normal.y > 0.7:
				boss.print_at(wall.position)
			queue_free()
		return
	global_position = to
	if mine or coming_back:
		if near(boss.middle(), from, to, 0.75):
			if mine:
				boss.returned(ball, bounty)
			queue_free()
			return
	if not mine and near(ball.global_position, from, to, ball.R + girth):
		if ball.ghost <= 0.0:
			ball.hurt(damage, from)
			if kind != "axe":
				queue_free()
	if age > 5.0:
		queue_free()

func near(p, from, to, reach):
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, from, to)) < reach
