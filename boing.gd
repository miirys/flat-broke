extends CharacterBody3D

signal died
signal struck(foe, how)
signal slammed(at)

const R = 0.48
const FALL = 23.0
const EARLY = 0.1
const LATE = 0.12

var vel = Vector3.ZERO
var hp = 100
var ghost = 0.0
var frozen = false
var yaw = 0.0

var stuck = false
var stuck_n = Vector3.UP
var stuck_to = null
var stuck_at = Vector3.ZERO
var stuck_speed = 0.0
var stuck_t = 0.0
var held = false
var let_go = 9.0
var chain = 0

var lunge = 0.0
var diving = false
var charged = true
var target = null
var combo = 0
var combo_t = 0.0

var squash = 0.0
var squash_v = 0.0
var squash_n = Vector3.UP
var face = 0.0
var flip = 0.0
var crest_a = 0.0
var crest_v = 0.0
var blink = 2.0
var was_vel = Vector3.ZERO

@onready var body = $body
@onready var spin = $body/spin
@onready var eyes = $body/spin/eyes
@onready var crest = $body/spin/crest
@onready var blob = $blob

func _ready():
	add_to_group("helmet")

func steer():
	if frozen:
		return Vector3.ZERO
	var x = Input.get_axis("left", "right")
	var y = Input.get_axis("forward", "back")
	if Dim.flat:
		return Vector3(x, 0, 0)
	return (Basis(Vector3.UP, yaw) * Vector3(x, 0, y)).limit_length(1.0)

func put(at, v = Vector3.ZERO):
	global_position = at
	vel = v
	stuck = false
	held = false
	lunge = 0.0
	diving = false
	charged = true
	reset_physics_interpolation()

func _unhandled_input(e):
	if frozen:
		return
	if e.is_action_pressed("squash") and not e.is_echo():
		held = true
	if e.is_action_released("squash"):
		held = false
		let_go = 0.0
	if e.is_action_pressed("hit") and not e.is_echo():
		attack()

func _physics_process(dt):
	if frozen or not Input.is_action_pressed("squash"):
		held = false
	let_go += dt
	ghost = max(0.0, ghost - dt)
	combo_t -= dt
	if combo_t < 0.0:
		combo = 0
	if stuck:
		hang(dt)
		return
	if lunge > 0.0:
		chase(dt)
	else:
		fly(dt)
	if Dim.flat:
		vel.z = (Dim.lane - global_position.z) * 14.0
	was_vel = vel
	var left = vel * dt
	for i in 4:
		var hit = move_and_collide(left)
		if not hit:
			break
		left = hit.get_remainder().slide(hit.get_normal())
		touch(hit)
		if stuck:
			break
	find_target()

func fly(dt):
	var s = steer()
	var side = Vector3(vel.x, 0, vel.z)
	var pull = 26.0 if side.dot(s) < 0 else 15.0
	var want = side + s * pull * dt
	var top = max(9.0, side.length())
	if want.length() > top:
		want = want.normalized() * top
	if frozen:
		want = want.lerp(Vector3.ZERO, min(1.0, 4 * dt))
	vel.x = want.x * (1.0 - 0.14 * dt)
	vel.z = want.z * (1.0 - 0.14 * dt)
	vel.y -= FALL * dt * (1.3 if held and vel.y < 0 else 1.0)
	vel.y = max(vel.y, -26.0)

# one button. at something its a lunge, at nothing its a dive
func attack():
	if stuck:
		kick(stuck_n, stuck_speed, false)
		stuck = false
	if not charged:
		return
	charged = false
	Snd.play("lunge", randf_range(0.95, 1.05), -4.0)
	if is_instance_valid(target):
		lunge = 0.4
		flip = TAU
		return
	diving = true
	flip = TAU
	vel = Vector3(vel.x * 0.4, -20.0, vel.z * 0.4) + steer() * 5.0

func chase(dt):
	lunge -= dt
	if not is_instance_valid(target) or not target.can_hit():
		lunge = 0.0
		vel *= 0.5
		return
	var to = target.middle() - global_position
	if to.length() < R + target.girth + 0.35:
		strike()
		return
	vel = to.normalized() * 23.0
	if lunge <= 0.0:
		vel *= 0.4

func strike():
	lunge = 0.0
	var t = target
	var away = (global_position - t.middle()) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.05 else Vector3.LEFT
	var mid = (global_position + t.middle()) / 2
	var how = t.take(self)
	squash_n = away
	squash = 0.4
	ghost = max(ghost, 0.3)
	if how == "block":
		vel = away * 9.0 + Vector3.UP * 5.0
		Fx.bump(0.4)
		return
	combo += 1
	combo_t = 2.2
	charged = true
	vel = away * 4.2 + Vector3.UP * (11.5 if how == "parry" else 9.5)
	Fx.star(mid, 3.4 if how == "parry" else 2.2)
	Fx.time_out(120 if how == "parry" else 60)
	Fx.bump(0.8 if how == "parry" else 0.45)
	struck.emit(t, how)

func find_target():
	if lunge > 0.0:
		return
	var best = 8.5
	var found = null
	for f in get_tree().get_nodes_in_group("foes"):
		if not f.can_hit() or not can_see(f.middle()):
			continue
		var to = f.middle() - global_position
		var d = to.length()
		if d > 8.5:
			continue
		var s = steer()
		if s.length() > 0.2:
			d -= s.dot(to.normalized()) * 2.0
		if not Dim.flat:
			var ahead = Basis(Vector3.UP, yaw) * Vector3.FORWARD
			if ahead.dot(to.normalized()) < -0.35:
				continue
		if f.open_now():
			d -= 4.0
		if d < best:
			best = d
			found = f
	target = found

func can_see(p):
	var q = PhysicsRayQueryParameters3D.create(global_position, p, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func touch(hit):
	var o = hit.get_collider()
	var n = hit.get_normal()
	var ov = o.linear_velocity if o is RigidBody3D else Vector3.ZERO
	var rel = vel - ov
	var into = -rel.dot(n)
	if into <= 0.05:
		return
	if lunge > 0.0 and o == target:
		strike()
		return
	lunge = 0.0
	charged = true
	if o is RigidBody3D:
		o.apply_impulse(-n * into * 0.5, hit.get_position() - o.global_position)
	if o.has_method("bonk"):
		o.bonk(self, into, n)
	if diving and n.y > 0.4:
		diving = false
		slam(hit.get_position())
		vel = n * 12.0 + steer() * 4.0
		squash_n = n
		squash = 0.5
		return
	diving = false
	if let_go < EARLY and into > 2.0:
		let_go = 9.0
		kick(n, into, true)
		return
	if held and into > 1.0:
		stuck = true
		stuck_n = n
		stuck_to = o
		stuck_at = global_position - o.global_position
		stuck_speed = into
		stuck_t = 0.0
		squash_n = n
		vel = Vector3.ZERO
		return
	var out = max(into * 0.62, 3.6 if n.y > 0.5 else 1.5)
	vel = rel + n * (into + out) + ov * 0.8
	if n.y > 0.5:
		chain = 0
	squash_n = n
	squash = max(squash, clamp(into * 0.028, 0.0, 0.42))
	if into > 2.5:
		Snd.play("bounce", randf_range(0.92, 1.08), -16.0 + min(into, 14.0) * 0.6)
	if into > 9.0:
		Fx.bits(hit.get_position(), Color("8d8794"), 6, 3.0)

func hang(dt):
	stuck_t += dt
	if not is_instance_valid(stuck_to) or stuck_to.collision_layer == 0:
		held = false
	else:
		global_position = stuck_to.global_position + stuck_at
	squash = lerp(squash, 0.48, min(1.0, 24 * dt))
	squash_v = 0.0
	if not held or stuck_t > 0.7:
		stuck = false
		kick(stuck_n, stuck_speed, stuck_t < LATE)

func kick(n, into, perfect):
	var p = lerp(7.0, 11.5, clamp(stuck_t / 0.5, 0.0, 1.0))
	if perfect:
		p = clamp(into * 1.12, 13.0, 19.0)
		chain += 1
		flip = TAU
		Snd.play("kick", 0.85 + min(chain, 8) * 0.09, -5.0)
		Fx.bump(0.25)
		Fx.bits(global_position - n * R, Color("fff0b8"), 8, 5.0)
	else:
		chain = 0
		Snd.play("jump", 1.0, -9.0)
	var s = steer()
	var d = n * 0.7 + Vector3.UP * 0.75 + s * 0.35
	if n.y > 0.5:
		d = n * 0.9 + s * 0.5
	elif n.y < -0.5:
		d = n + s * 0.6
	vel = d.normalized() * p
	squash_n = n
	squash = -0.28 if perfect else -0.15
	squash_v = 0.0

func slam(at):
	slammed.emit(at)
	Snd.play("hit", 0.8, -2.0)
	Fx.star(at, 2.6)
	Fx.bits(at, Color("b9a98c"), 12, 6.0)
	Fx.bump(0.5)
	for f in get_tree().get_nodes_in_group("foes"):
		if f.can_hit() and f.middle().distance_to(at) < 2.6 + f.girth:
			f.shocked(self)

func hurt(n, from):
	if ghost > 0.0 or frozen or hp <= 0:
		return
	hp -= n
	ghost = 1.1
	combo = 0
	stuck = false
	lunge = 0.0
	var away = (global_position - from) * Vector3(1, 0, 1)
	if away.length() < 0.1:
		away = Vector3.LEFT
	vel = away.normalized() * 7.0 + Vector3.UP * 7.0
	Snd.play("hurt")
	Fx.number(global_position, n, Color("ff6b5e"), 1.2)
	Fx.time_out(70)
	Fx.bump(0.7)
	if hp <= 0:
		hp = 0
		frozen = true
		Snd.play("clang", 0.8)
		died.emit()

func _process(dt):
	if not stuck:
		squash_v += (-squash * 420.0 - squash_v * 16.0) * dt
		squash = clamp(squash + squash_v * dt, -0.4, 0.55)
	var s = 1.0 - squash
	var w = 1.0 / sqrt(max(s, 0.3))
	var up = squash_n
	if abs(squash) < 0.02 and vel.length() > 3.0:
		up = vel.normalized()
		s = 1.0 + clamp(vel.length() * 0.007, 0.0, 0.13)
		w = 1.0 / sqrt(s)
	var b = Basis()
	if up.dot(Vector3.UP) < -0.999:
		b = Basis(Vector3.RIGHT, PI)
	else:
		b = Basis(Quaternion(Vector3.UP, up))
	body.basis = b * Basis.from_scale(Vector3(w, s, w)) * b.inverse()
	body.position = -squash_n * R * clamp(squash, 0.0, 1.0)

	var side = Vector3(vel.x, 0, vel.z)
	if is_instance_valid(target) and not frozen:
		side = (target.middle() - global_position) * Vector3(1, 0, 1)
	if side.length() > 0.6:
		var a = atan2(side.x, side.z)
		# three quarter in 2d or you only see his ear
		if Dim.flat:
			a = 0.95 * sign(side.x)
		face = lerp_angle(face, a, min(1.0, 12 * dt))
	flip = move_toward(flip, 0.0, dt * 15.0)
	var roll = clamp(side.length() * 0.035, 0.0, 0.35) if not is_instance_valid(target) else 0.1
	spin.basis = Basis(Vector3.UP, face) * Basis(Vector3.RIGHT, roll + flip)
	crest_v += (-(vel.y - was_vel.y) * 0.4 - crest_a * 150.0 - crest_v * 9.0 + clamp(vel.y, -9, 9) * 2.0) * dt
	crest_a = clamp(crest_a + crest_v * dt, -0.4, 0.4)
	crest.rotation.x = crest_a
	blink -= dt
	if blink < 0.0:
		blink = randf_range(1.6, 4.5)
	var shut = 0.08 if blink < 0.1 else 1.0
	if held or squash > 0.25:
		shut = 0.45
	eyes.scale.y = lerp(eyes.scale.y, shut, min(1.0, 40 * dt))
	body.visible = ghost <= 0.0 or frozen or fmod(ghost, 0.14) > 0.05 or lunge > 0.0

	var p = get_global_transform_interpolated().origin
	var q = PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 30.0, 1 | 4)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	blob.visible = not hit.is_empty()
	if hit:
		blob.global_position = hit.position + Vector3.UP * 0.03
		blob.global_basis = Basis.from_scale(Vector3.ONE * clamp(1.15 - (p.y - hit.position.y) * 0.05, 0.4, 1.1))
