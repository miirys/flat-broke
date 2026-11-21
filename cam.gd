extends Camera3D

var ball
var yaw = 0.0
var pitch = -0.3
var sens = 0.0026
var spot = Vector3.ZERO
var flat_x = 0.0
var ahead = 0.0
var t = 0.0
var low = -100.0
var left_end = -1000.0
var right_end = 1000.0
var fall = 0.0
var shot = null
var shot_k = 0.0
var last_shot = null
var wait = 0.0

func _unhandled_input(e):
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not shot and not Dim.flat:
		yaw -= e.relative.x * sens
		pitch = clamp(pitch - e.relative.y * sens, -1.1, 0.4)

func snap():
	spot = ball.global_position
	flat_x = spot.x
	shot = null
	shot_k = 0.0

func _process(dt):
	if not ball:
		return
	t += dt
	var p = ball.get_global_transform_interpolated().origin
	spot = spot.lerp(p, 1.0 - exp(-14.0 * dt))
	ball.yaw = yaw
	var k = Dim.k
	# zooms out while it pulls back, so the middle stays the same size and the depth goes
	var f = lerp(66.0, 7.0, pow(k, 0.4))
	var half = lerp(3.8, 5.4, k)
	var d = half / tan(deg_to_rad(f * 0.5))
	var dir = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3.BACK
	var mid = spot + Vector3.UP * 0.8
	if k < 0.3:
		d = room_behind(mid, dir, d)
		mid.y += max(0.0, 3.0 - d) * 0.5
	if k > 0.001:
		ahead = lerp(ahead, clamp(ball.vel.x * 0.28, -2.2, 2.2), 1.0 - exp(-2.0 * dt))
		flat_x = lerp(flat_x, p.x + ahead, 1.0 - exp(-6.0 * dt))
		var wide = half * get_viewport().get_visible_rect().size.aspect()
		var x = clamp(flat_x, left_end + wide, max(left_end + wide, right_end - wide))
		var y = max(spot.y + 1.2, low + half - 1.6)
		dir = dir.slerp(Vector3.BACK, smoothstep(0.0, 0.9, k)) if dir.dot(Vector3.BACK) > -0.98 else Vector3.BACK
		mid = mid.lerp(Vector3(x, y, Dim.lane), k)
	var at = mid + dir.normalized() * d
	var b = Basis.looking_at(mid - at, Vector3.UP)
	if fall > 0.0:
		at = at.lerp(p + Vector3(0, 6.5, 0.6), fall)
		b = b.slerp(Basis.looking_at(p - at, Vector3.FORWARD), fall)
		f = lerp(f, 82.0, fall)
	if shot:
		last_shot = shot
	shot_k = move_toward(shot_k, 1.0 if shot else 0.0, dt * 1.3)
	if shot_k > 0.0 and is_instance_valid(last_shot):
		var q = smoothstep(0.0, 1.0, shot_k)
		at = at.lerp(last_shot.global_position, q)
		b = b.orthonormalized().slerp(last_shot.global_basis.orthonormalized(), q)
		f = lerp(f, last_shot.fov, q)
		d = lerp(d, 6.0, q)
	var s = Fx.shake * Fx.shake
	var j = Vector3(sin(t * 71.0), sin(t * 83.0 + 1.0), 0) * 0.2 * s
	global_transform = Transform3D(b, at + b * j)
	fov = f
	near = 0.08 if k < 0.5 else 1.0
	if not is_position_behind(p):
		Dim.spot(unproject_position(p) / get_viewport().get_visible_rect().size)

func room_behind(mid, dir, d):
	var q = PhysicsRayQueryParameters3D.create(mid, mid + dir * (d + 0.4), 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	return max(1.2, mid.distance_to(hit.position) - 0.4) if hit else d
