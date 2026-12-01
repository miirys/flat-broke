extends Camera3D

const PX = 24.0

var ball
var yaw = 0.0
var pitch = -0.3
var spot = Vector3.ZERO
var flat_at = Vector2.ZERO
var ahead = 0.0
var t = 0.0
var low = -100.0
var left_end = -1000.0
var right_end = 1000.0
var fall = 0.0
var shot = null
var last_shot = null
var shot_k = 0.0
var tall = 10.0
var close = 0.0
var box = AABB()
var face = 0.0
var turn = PI
var lift = 0.0
var clear_t = 0.0
var hands_off = 0.0

@export var swing = 0.8

func _unhandled_input(e):
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not shot and not Dim.flat:
		yaw -= e.relative.x * Set.mouse * 0.0026
		pitch = clamp(pitch - e.relative.y * Set.mouse * 0.0026, -1.1, 0.4)
		hands_off = 1.5

func snap():
	spot = ball.global_position
	flat_at = Vector2(spot.x, spot.y + 1.6)
	shot_k = 1.0 if shot else 0.0

func _process(dt):
	if not ball:
		return
	t += dt
	var p = ball.get_global_transform_interpolated().origin
	spot = spot.lerp(p, minf(14 * dt, 1.0))
	hands_off -= dt
	if not shot and Dim.k < 0.01 and fall <= 0.0 and not ball.wide_view and not ball.frozen and hands_off <= 0.0:
		lazy(dt)
	yaw = face + clamp(angle_difference(face, yaw), -turn, turn)
	ball.yaw = yaw
	side_spot(p, dt)
	var k = Dim.k
	if k > 0.995 and not shot and shot_k <= 0.0 and fall <= 0.0:
		flat_cam()
	else:
		deep_cam(p, k, dt)
	if not is_position_behind(p):
		Dim.spot(unproject_position(p) / get_viewport().get_visible_rect().size)

func side_spot(p, dt):
	tall = get_window().size.y / Dim.px() / PX
	var wide = tall * get_window().size.aspect() / 2
	ahead = lerp(ahead, clamp(ball.vel.x * 0.25, -2.0, 2.0), 2 * dt)
	flat_at.x = lerp(flat_at.x, p.x + ahead, 6 * dt)
	flat_at.y = lerp(flat_at.y, p.y + 1.6, 5 * dt)
	if right_end - left_end < wide * 2:
		flat_at.x = (left_end + right_end) / 2
	else:
		flat_at.x = clamp(flat_at.x, left_end + wide, right_end - wide)
	flat_at.y = max(flat_at.y, low + tall / 2 - 1.5)

func flat_cam():
	projection = PROJECTION_ORTHOGONAL
	size = tall * lerpf(1.0, 0.57, close)
	near = 1.0
	far = 120.0
	var at = Vector3(flat_at.x, flat_at.y, Dim.lane + 50.0)
	at.x = lerpf(at.x, spot.x + 0.55, close)
	at.y = lerpf(at.y, spot.y + 0.65, close)
	at.x += sin(t * 71.0) * Fx.shake * Fx.shake * 0.3
	at.y += sin(t * 83.0) * Fx.shake * Fx.shake * 0.3
	at.x = round(at.x * PX) / PX
	at.y = round(at.y * PX) / PX
	global_transform = Transform3D(Basis(), at)

func deep_cam(p, k, dt):
	projection = PROJECTION_PERSPECTIVE
	near = 0.08 if k < 0.5 else 1.0
	far = 220.0
	# dolly zoom. dont touch
	var f = lerp(64.0, 5.0, pow(k, 0.4))
	var half = lerp(3.7, tall / 2, k)
	var d = half / tan(deg_to_rad(f / 2))
	var dir = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clamp(pitch - lift, -1.2, 0.4)) * Vector3.BACK
	var mid = spot + Vector3.UP * 0.8
	if k < 0.3:
		d = room_behind(mid, dir, d)
		mid.y += max(0.0, 3.0 - d) * 0.5
	if k > 0.001:
		if dir.dot(Vector3.BACK) < -0.95:
			dir = Vector3.RIGHT
		dir = dir.slerp(Vector3.BACK, smoothstep(0.0, 0.8, k))
		mid = mid.lerp(Vector3(flat_at.x, flat_at.y, Dim.lane), k)
	var at = mid + dir.normalized() * d
	# dont leave the room
	if box.size != Vector3.ZERO:
		at = at.lerp(at.clamp(box.position, box.end), 1.0 - smoothstep(0.0, 0.3, k))
	if k < 0.3 and not shot:
		see_him(at, p, dt)
	var b = Basis.looking_at(mid - at, Vector3.UP)
	if fall > 0.0:
		at = at.lerp(p + Vector3(0, 5.5, 1.2), fall)
		b = b.slerp(Basis.looking_at(p - at, Vector3.FORWARD), fall)
		f = lerp(f, 72.0, fall)
	if shot:
		last_shot = shot
	var want_shot = 1.0 if shot else 0.0
	shot_k = want_shot if Set.reduce_motion else move_toward(shot_k, want_shot, dt * 1.3)
	if shot_k > 0.0 and is_instance_valid(last_shot):
		var q = smoothstep(0.0, 1.0, shot_k)
		at = at.lerp(last_shot.global_position, q)
		b = b.orthonormalized().slerp(last_shot.global_basis.orthonormalized(), q)
		f = lerp(f, last_shot.fov, q)
	var s = Fx.shake * Fx.shake * 0.2
	at += b * Vector3(sin(t * 71.0), sin(t * 83.0), 0) * s
	global_transform = Transform3D(b, at)
	fov = f

func lazy(dt):
	var v = Vector3(ball.vel.x, 0, ball.vel.z)
	if v.length() < 2.0 or ball.lunge > 0.0 or ball.stuck or is_instance_valid(ball.target):
		return
	var want = atan2(-v.x, -v.z)
	if abs(angle_difference(yaw, want)) > 2.2:
		return
	yaw = lerp_angle(yaw, want, swing * dt * min(v.length() / 8.0, 1.0))

# comes down slow or it bobs
func see_him(at, p, dt):
	var q = PhysicsRayQueryParameters3D.create(at, p, 1)
	if get_world_3d().direct_space_state.intersect_ray(q):
		clear_t = 0.0
		lift = move_toward(lift, 0.9, dt * 1.6)
	else:
		clear_t += dt
		if clear_t > 1.0:
			lift = move_toward(lift, 0.0, dt * 0.3)

func room_behind(mid, dir, d):
	var q = PhysicsRayQueryParameters3D.create(mid, mid + dir * (d + 0.4), 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		return max(1.2, mid.distance_to(hit.position) - 0.4)
	return d
