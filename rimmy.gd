extends Node3D

var ball
var hop = 0.0
var pace = 1.5
var follow = true
var aim = Vector3.ZERO
var mood = ""
var saying = 0
var flat_t = 0.0
var careful = false
var wob
var leaping = false
var jump

@onready var pic = $pic
@onready var bubble = $bubble

func _ready():
	ball = get_tree().get_first_node_in_group("helmet")

func middle():
	return global_position + Vector3.UP * 0.5

func feel(m):
	mood = m

func _process(dt):
	if leaping:
		return
	if follow and not Talk.open:
		keep_up()
	var to = (aim - global_position) * Vector3(1, 0, 1)
	var near = 0.9 if follow and hop == 0.0 else 0.4
	var moving = to.length() > near and (not Talk.open or not follow)
	# dont stop in the air
	if hop > 0.0 and fmod(hop, TAU) < PI:
		moving = true
	if moving:
		if not careful:
			hop += dt * 7.5
			var speed = pace
			if follow:
				speed = clamp(to.length() * 2.2, 1.5, 11.0)
			global_position += to.normalized() * min(speed * dt * max(0.0, sin(hop)) * 1.6, to.length())
		else:
			if hop == 0.0:
				hop = PI * 1.5
			hop += dt * (6.0 if sin(hop) >= 0.0 else 10.0)
			var speed = minf(pace, 0.9 + to.length() * 0.8)
			global_position += to.normalized() * min(speed * dt * max(0.0, sin(hop)) * 1.6, to.length())
	else:
		if hop > 0.0 and not Set.reduce_motion and flat_t <= 0.0:
			settle()
		hop = 0.0
	var down = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, global_position + Vector3.DOWN * 4.0, 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(down)
	if hit:
		global_position.y = lerp(global_position.y, hit.position.y, minf(14 * dt, 1.0))
	elif follow:
		global_position.y = lerp(global_position.y, aim.y, 10 * dt)
	if moving:
		pic.position.y = max(0.0, sin(hop)) * 0.45
	else:
		pic.position.y = lerp(pic.position.y, 0.0, minf(12 * dt, 1.0))
	if mood != "":
		pic.go(mood)
	else:
		pic.go("hop" if moving else "idle")
		# hop frames go land, squat, jump, fall so match them to the hop
		if moving:
			pic.pause()
			pic.frame = (int(fmod(hop, TAU) / TAU * 8.0) + 2) % 8
	if flat_t > 0.0:
		flat_t -= dt
		pic.go("scared")
		pic.position.y = 0.0
		if flat_t <= 0.0:
			wob = create_tween()
			if Set.reduce_motion:
				wob.tween_property(pic, "squish", Vector2.ONE, 0.2)
			else:
				wob.tween_property(pic, "squish", Vector2.ONE, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var cam = get_viewport().get_camera_3d()
	if cam:
		pic.flip_h = cam.global_basis.x.dot(to if moving else ball.global_position - global_position) < 0

func squash(at):
	if not visible or global_position.distance_to(at) > 8.0:
		return
	if wob:
		wob.kill()
	flat_t = 0.3
	pic.squish = Vector2(1.6, 0.4)

func settle():
	if wob:
		wob.kill()
	pic.squish = Vector2(1.1, 0.9)
	wob = create_tween()
	wob.tween_property(pic, "squish", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func leap(to):
	leaping = true
	hop = 0.0
	pic.position.y = 0.0
	aim = to
	var from = global_position
	var up = 1.0 + maxf(to.y - from.y, 0.0) * 0.6
	jump = create_tween()
	jump.tween_method(func(k): global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * up, 0.0, 1.0, 0.55)
	jump.tween_callback(landed)

func landed():
	leaping = false
	land()
	settle()

func stop_leap():
	if jump:
		jump.kill()
	leaping = false

func land():
	var down = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.5, global_position + Vector3.DOWN * 4.0, 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(down)
	if hit:
		global_position.y = hit.position.y
	pic.position.y = 0.0
	hop = 0.0

func keep_up():
	var off = Vector3(-1.9 * sign(ball.look.x + 0.01), 0, 0)
	if not Dim.flat:
		off = Basis(Vector3.UP, ball.yaw) * Vector3(-1.3, 0, 0.6)
	var from = ball.blob.global_position
	aim = from + off
	var side = PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.4, aim + Vector3.UP * 0.4 + off.normalized() * 0.6, 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(side)
	if hit:
		aim = from + off.normalized() * maxf(from.distance_to(hit.position - Vector3.UP * 0.4) - 0.6, 0.0)
	var way = PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.4, aim + Vector3.UP * 0.4, 1)
	if get_world_3d().direct_space_state.intersect_ray(way):
		way.to = from + Vector3.UP * 0.4
		aim = global_position if get_world_3d().direct_space_state.intersect_ray(way) else from
	if aim.distance_to(global_position) > 14.0:
		global_position = aim

func mutter(s):
	saying += 1
	var me = saying
	bubble.pixel_size = 0.021 if Set.big_text else 0.017
	bubble.show()
	for i in s.length():
		if me != saying:
			return
		bubble.text = s.left(i + 1)
		if i % 3 == 0:
			Snd.blip("rimmy")
		await get_tree().create_timer(0.035, false).timeout
	await get_tree().create_timer(2.2 + s.length() * 0.04, false).timeout
	if me == saying:
		bubble.hide()
