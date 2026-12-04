extends CharacterBody3D

signal died
signal struck(foe, how)
signal slammed(at)
signal bounced(off)

const R = 0.48
const FALL = 23.0

@export var coyote = 0.14
@export var buffer = 0.12
@export var hang_k = 0.75
@export var lip = 0.2
@export var wind_up = 0.05

var vel = Vector3.ZERO
var hp = 100
var ghost = 0.0
var frozen = false
var yaw = 0.0
var wide_view = false
var was_vel = Vector3.ZERO

# floor bounce
var stuck = false
var stuck_to = null
var stuck_at = Vector3.ZERO
var stuck_speed = 0.0
var stuck_t = 0.0
var held = false
var held_for = 0.0
var let_go = 9.0
var chain = 0
var ground = 9.0

# walls
var wall_n = Vector3.ZERO
var wall_t = 9.0
var wall_speed = 0.0
var wall_wait = 0.0
var no_steer = 0.0
var wall_count = 0
var fresh = 9.0
var stairs = 0

# hitting things
var lunge = 0.0
var diving = false
var dive_from = 0.0
var spinning = 0.0
var spin_wait = 0.0
var charged = true
var target = null
var combo = 0
var combo_t = 0.0
var held_by = null
var mash = 0.0
var mash_t = 0.0
var taken = ""
var wind = 0.0
var dash = 0.0

var squash = 0.0
var squash_v = 0.0
var squash_n = Vector3.UP
var face = 0.6
var flip = 0.0
var spin_tw
var blink = 2.0
var look = Vector3.RIGHT
var rimmy
var floor_at = Vector3.ZERO

@onready var pic = $pic
@onready var blob = $blob
@onready var glow = $glow
@onready var trail = $trail.get_children()
var stamp_t = 0.0
var impact = 0.0
var stamp_i = 0
var stamp_age = []

func _ready():
	add_to_group("helmet")
	# moved in _process, interpolation smears them
	stamp_age.resize(trail.size())
	stamp_age.fill(9.0)
	for g in trail:
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func steer():
	if frozen or held_by:
		return Vector3.ZERO
	var x = Input.get_axis("left", "right")
	var y = Input.get_axis("forward", "back")
	if Dim.flat:
		return Vector3(x, 0, 0)
	return (Basis(Vector3.UP, yaw) * Vector3(x, 0, y)).limit_length(1.0)

func put(at, v = Vector3.ZERO):
	global_position = at
	floor_at = at
	vel = v
	stuck = false
	held = false
	held_by = null
	lunge = 0.0
	spinning = 0.0
	diving = false
	charged = true
	wall_t = 9.0
	wind = 0.0
	dash = 0.0
	reset_physics_interpolation()

func slide_to(at):
	move_and_collide(at - global_position)

func _unhandled_input(e):
	if frozen or Talk.open:
		return
	if e.is_action_pressed("squash") and not e.is_echo() and (taken != "jump" or held_by):
		held = true
		held_for = 0.0
		fresh = 0.0
		if not held_by and ground < coyote + (0.06 if Set.easy else 0.0):
			hop()
	if e.is_action_released("squash"):
		if held:
			let_go = 0.0
		held = false
	if e.is_action_pressed("hit") and not e.is_echo() and not held_by:
		attack()
	if e.is_action_pressed("spin") and not e.is_echo():
		whirl()

func wiggle(dt):
	if Input.is_action_pressed("hit") or Input.is_action_pressed("squash"):
		mash += dt * (1.5 if Set.easy else 1.0)
	else:
		mash = max(0.0, mash - dt * 1.5)
		return
	mash_t -= dt
	if mash_t <= 0.0:
		mash_t = 0.14
		squash = 0.2 + mash * 0.25
		squash_n = Vector3.UP
		Snd.play("bounce", 1.1 + mash * 0.5, -8.0)
	if mash >= 1.0:
		held_by.let_me_go()
		held_by = null
		mash = 0
		vel = Vector3(0, 6, 0)
		ghost = 0.8
		Snd.play("jump", 1.2, -4.0)

func hop():
	if taken == "jump":
		return
	ground = 9.0
	fresh = 9.0
	vel.y = max(vel.y, 8.6)
	squash = -0.16
	squash_n = Vector3.UP
	Snd.play("jump", 1.0, -8.0)

func _physics_process(dt):
	if Talk.open:
		return
	if frozen or not Input.is_action_pressed("squash"):
		held = false
	if held:
		held_for += dt
	let_go += dt
	fresh += dt
	ground += dt
	wall_t += dt
	wall_wait -= dt
	no_steer -= dt
	spin_wait -= dt
	ghost = max(0.0, ghost - dt)
	combo_t -= dt
	if combo_t < 0.0:
		combo = 0
	if held_by:
		if is_instance_valid(held_by):
			global_position = held_by.grip()
			vel = Vector3.ZERO
			if not frozen:
				wiggle(dt)
		else:
			held_by = null
		return
	if stuck:
		hang(dt)
		return
	dash -= dt
	if wind > 0.0:
		wind -= dt
		vel = vel.lerp(Vector3.ZERO, 14 * dt)
		if wind <= 0.0:
			go_dash()
	if lunge > 0.0:
		chase(dt)
	else:
		fly(dt)
	if spinning > 0.0:
		whirling(dt)
	if Dim.flat:
		vel.z = (Dim.lane - global_position.z) * 14.0
	was_vel = vel
	var steps = maxi(1, ceili(vel.length() * dt / R))
	for step in steps:
		var left = vel * dt / steps
		for i in 4:
			var hit = move_and_collide(left)
			if not hit:
				break
			left = hit.get_remainder().slide(hit.get_normal())
			touch(hit)
			if stuck:
				break
		if stuck:
			break
	walls()
	find_target()

func fly(dt):
	var s = steer()
	if no_steer > 0.0 and s.dot(wall_n) < 0:
		s = Vector3.ZERO
	if s.length() > 0.2:
		look = s
	var side = Vector3(vel.x, 0, vel.z)
	var pull = 15.0
	if side.dot(s) < 0:
		pull = 28.0
	var top = max(8.6, side.length())
	side = (side + s * pull * dt).limit_length(top)
	var drag = 0.2
	if s.length() < 0.1 and ground < 0.15:
		drag = 5.0
	side *= 1.0 - drag * dt
	vel.x = side.x
	vel.z = side.z
	var g = FALL
	if held and vel.y < 0:
		g = FALL * 1.3
	elif abs(vel.y) < 2.0:
		g = FALL * hang_k
	vel.y -= g * dt
	if wall_t < 0.06 and vel.y < -3.5 and s.dot(wall_n) < -0.5:
		vel.y = lerp(vel.y, -3.5, 8 * dt)
	vel.y = max(vel.y, -26.0)

func attack():
	if taken == "attack":
		return
	if stuck:
		kick(stuck_speed, false)
		stuck = false
	if not charged or wind > 0.0:
		return
	charged = false
	wind = wind_up
	var to = Vector3.DOWN
	if is_instance_valid(target):
		to = (target.middle() - global_position).normalized()
	elif ground < 0.2:
		to = look.normalized()
	squash_n = to
	squash = 0.28
	squash_v = 0.0

func go_dash():
	Snd.play("lunge", randf_range(0.95, 1.05), -4.0)
	if is_instance_valid(target) and target.can_hit():
		lunge = 0.4
		squash_n = (target.middle() - global_position).normalized()
		squash = -0.35
		return
	if ground < 0.3:
		vel = look.normalized() * 14.0 + Vector3.UP * 3.0
		dash = 0.22
		squash_n = look
		squash = -0.3
		Fx.bits(global_position + Vector3.DOWN * R * 0.8, Color("525679"), 5, 3.0)
		return
	diving = true
	dive_from = global_position.y
	vel = Vector3(vel.x * 0.4, -21.0, vel.z * 0.4) + steer() * 5.0
	squash_n = Vector3.UP
	squash = -0.3

func whirl():
	if taken == "attack":
		return
	if spin_wait > 0.0 or stuck or held_by:
		return
	spin_wait = 3.5
	spinning = 0.5
	lunge = 0.0
	Snd.play("spin")
	Fx.bump(0.3)
	if vel.y < 4.0:
		vel.y = 4.0
	spin_tw = create_tween()
	spin_tw.tween_property(self, "flip", -0.35, 0.07)
	spin_tw.tween_property(self, "flip", TAU + 0.2, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	spin_tw.tween_property(self, "flip", TAU, 0.12)
	spin_tw.tween_callback(func(): flip = 0.0)

func whirling(dt):
	var before = spinning
	spinning -= dt
	if int(before * 10.0) == int(spinning * 10.0):
		return
	for f in get_tree().get_nodes_in_group("foes"):
		if f.can_hit() and f.middle().distance_to(global_position) < 2.6 + f.girth:
			impact = vel.length()
			f.whacked(self)
			impact = 0.0
			Fx.star(f.middle(), 1.6)
			Fx.time_out(35)

func chase(dt):
	lunge -= dt
	if not is_instance_valid(target) or not target.can_hit():
		lunge = 0.0
		vel *= 0.5
		return
	var to = target.middle() - global_position
	if to.length() < R + target.girth + 0.4:
		strike()
		return
	vel = to.normalized() * 25.0
	if lunge <= 0.0:
		vel *= 0.4

func strike():
	lunge = 0.0
	var f = target
	var away = (global_position - f.middle()) * Vector3(1, 0, 1)
	if away.length() < 0.05:
		away = -look
	away = away.normalized()
	var mid = (global_position + f.middle()) / 2
	var to = f.middle() - global_position
	impact = vel.length()
	var how = f.take(self)
	impact = 0.0
	squash_n = away
	squash = 0.45
	ghost = max(ghost, 0.3)
	if how == "block":
		vel = away * 11.0 + Vector3.UP * 5.5
		Fx.bump(0.5)
		Fx.bits(mid, Color("ffd98a"), 10, 7.0)
		return
	combo += 1
	combo_t = 2.2
	charged = true
	vel = away * 4.2 + Vector3.UP * 9.5
	if how == "parry":
		vel.y = 11.5
	Fx.slash(mid, to, combo)
	Fx.star(mid, 3.6 if how == "parry" else 2.4)
	Fx.time_out(110 if how == "parry" else 60)
	Fx.bump(0.9 if how == "parry" else 0.55)
	struck.emit(f, how)

func find_target():
	if lunge > 0.0 or wind > 0.0:
		return
	var best = 7.5
	var found = null
	for f in get_tree().get_nodes_in_group("foes"):
		if not f.can_hit():
			continue
		var to = f.middle() - global_position
		var d = to.length()
		if d > 7.5:
			continue
		var s = steer()
		if s.length() > 0.2:
			d -= s.dot(to.normalized()) * 2.0
		if not Dim.flat and not wide_view:
			var ahead = Basis(Vector3.UP, yaw) * Vector3.FORWARD
			if ahead.dot(to.normalized()) < -0.35:
				continue
		if f.open_now():
			d -= 4.0
		if f == target:
			d -= 1.2
		if d < best and can_see(f.middle()):
			best = d
			found = f
	target = found

func can_see(p):
	var q = PhysicsRayQueryParameters3D.create(global_position, p, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func touch(hit):
	var o = hit.get_collider()
	var n = hit.get_normal()
	var ov = Vector3.ZERO
	if o is RigidBody3D:
		ov = o.linear_velocity
	var rel = vel - ov
	var into = -rel.dot(n)
	if into <= 0.02:
		return
	if lunge > 0.0 and o == target:
		strike()
		return
	lunge = 0.0
	if o is RigidBody3D:
		o.apply_impulse(-n * into * 0.5, hit.get_position() - o.global_position)
	if o.has_method("bonk"):
		o.bonk(self, into, n)
	if n.y > 0.5:
		floor_hit(o, n, into, rel, ov, hit.get_position())
	elif n.y < -0.5:
		if vel.y > 0.0 and n.y > -0.95:
			var out = Vector3(n.x, 0, n.z).normalized()
			if vel.dot(out) < 0.0:
				vel -= out * vel.dot(out)
			move_and_collide(out * 0.08)
			return
		vel = rel + n * into
	else:
		if abs(n.y) < 0.3 and pop_up(n):
			return
		vel = rel + n * into * 1.02 + ov
		if abs(n.y) < 0.15:
			wall_n = n
			wall_speed = into
			wall_t = 0.0
		if into > 5.0:
			squash_n = n
			squash = max(squash, 0.2)
			Snd.play("bounce", 0.8, -10.0)

func pop_up(n):
	if vel.y < -5.0 or stuck or lunge > 0.0:
		return false
	var p = global_position
	var from = p - n * (R + 0.15) + Vector3.UP * lip
	var q = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (lip + R), 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.normal.y < 0.7 or hit.position.y < p.y - R + 0.05:
		return false
	var need = hit.position.y + R + 0.05 - p.y
	var head = PhysicsRayQueryParameters3D.create(p, p + Vector3.UP * (need + R), 1)
	if not get_world_3d().direct_space_state.intersect_ray(head).is_empty():
		return false
	vel.y = max(vel.y, sqrt(2.0 * FALL * max(need, 0.05)))
	return true

func floor_hit(o, n, into, rel, ov, at):
	floor_at = global_position
	stuck_to = o
	ground = 0.0
	charged = true
	wall_count = 0
	if diving:
		diving = false
		slam(at)
		vel = n * 11.0 + steer() * 4.0
		squash_n = n
		squash = 0.5
		return
	if taken != "jump" and let_go < (0.18 if Set.easy else 0.1) and held_for > 0.08 and into > 3.0:
		let_go = 9.0
		kick(into, true)
		return
	if taken != "jump" and held and into > 2.0 and held_for > 0.03:
		stuck = true
		stuck_at = global_position - o.global_position
		stuck_speed = into
		stuck_t = 0.0
		squash_n = n
		vel = Vector3.ZERO
		Snd.play("squish", randf_range(0.94, 1.06), -6.0)
		return
	var out = into * 0.5
	if stairs > 0 or into < 4.0:
		out = 0.0
		if steer().length() > 0.3 and stairs == 0:
			out = 2.6
	vel = rel + n * (into + out) + ov * 0.8
	chain = 0
	squash_n = n
	squash = max(squash, clamp(into * 0.028, 0.0, 0.42))
	if into > 3.0:
		Snd.play("bounce", randf_range(0.92, 1.08), -16.0 + min(into, 14.0) * 0.6)
	if into > 9.0:
		Fx.bits(at, Color("525679"), 6, 3.0)
	elif into > 6.0:
		Fx.bits(at, Color("525679"), 3, 2.0)
	if taken != "jump" and fresh < buffer + (0.06 if Set.easy else 0.0):
		hop()

func walls():
	if taken == "jump" or frozen or wall_t > 0.07 or wall_wait > 0.0 or wall_count >= 3 or stairs > 0 or stuck:
		return
	if ground < 0.12 or steer().dot(wall_n) > -0.5:
		return
	var long_hold = held_for > 0.1 and let_go < (0.12 if Set.easy else 0.07)
	if fresh > (0.14 if Set.easy else 0.09) and not long_hold:
		return
	if not good_wall():
		return
	fresh = 9.0
	let_go = 9.0
	wall_wait = 0.3
	wall_count += 1
	no_steer = 0.1
	var along = vel - wall_n * vel.dot(wall_n)
	along.y = 0
	var out = 5.6
	var up = 10.3
	if long_hold and wall_speed > 6.0:
		out = clamp(5.8 + (wall_speed - 6.0) * 0.35, 5.8, 8.8)
		up = 12.0
	vel = wall_n * out + along.limit_length(3.0) * 0.5 + Vector3.UP * up
	look = wall_n
	charged = true
	squash_n = wall_n
	squash = 0.4
	flip = TAU
	Snd.play("wallkick", 1.0 + wall_count * 0.08, -4.0)
	Fx.bits(global_position - wall_n * R, Color("70769c"), 7, 5.0)
	Fx.bump(0.2)

func good_wall():
	var space = get_world_3d().direct_space_state
	var p = global_position
	for y in [-0.5, 0.5]:
		var q = PhysicsRayQueryParameters3D.create(p + Vector3.UP * y, p + Vector3.UP * y - wall_n * 0.9, 1)
		if space.intersect_ray(q).is_empty():
			return false
	var down = PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 1.1, 1)
	return space.intersect_ray(down).is_empty()

func hang(dt):
	stuck_t += dt
	if not is_instance_valid(stuck_to) or stuck_to.collision_layer == 0:
		held = false
	else:
		global_position = stuck_to.global_position + stuck_at
	ground = 0.0
	squash = lerp(squash, 0.48, 24 * dt)
	squash_v = 0.0
	if taken == "jump" or not held or stuck_t > 0.6:
		stuck = false
		if taken != "jump":
			kick(stuck_speed, stuck_t < 0.13)

func kick(into, perfect):
	var p = lerp(8.0, 11.0, clamp(stuck_t / 0.5, 0.0, 1.0))
	ground = 9.0
	if perfect:
		p = clamp(into * 1.12, 13.0, 19.0)
		chain += 1
		flip = TAU
		Snd.play("kick", 0.85 + min(chain, 8) * 0.09, -5.0)
		Fx.bump(0.25)
		Fx.bits(global_position + Vector3.DOWN * R, Color("7fd4ff"), 8, 5.0)
	else:
		chain = 0
		Snd.play("jump", 1.0, -9.0)
	if is_instance_valid(stuck_to) and stuck_to.has_meta("brim"):
		p = maxf(p, 17.5)
	bounced.emit(stuck_to)
	vel = (Vector3.UP * 0.9 + steer() * 0.5).normalized() * p
	squash_n = Vector3.UP
	squash = -0.28 if perfect else -0.15
	squash_v = 0.0

func slam(at):
	slammed.emit(at)
	Snd.play("hit", 0.8, -2.0)
	# side view gets just the ring and the bits, the burst is too much there
	if not Dim.flat:
		Fx.star(at, 2.6)
	Fx.ring(at, Color("7fd4ff"), 2.8)
	Fx.bits(at, Color("525679"), 12, 6.0)
	Fx.bump(0.5)
	for f in get_tree().get_nodes_in_group("foes"):
		if f.can_hit() and f.middle().distance_to(at) < 2.7 + f.girth:
			f.shocked(self)

func oomph(n):
	return roundi(n * clampf(1.15 + (impact - 14.0) * 0.02, 1.0, 1.45))

func hurt(n, from):
	if ghost > 0.0 or frozen or Talk.open or hp <= 0:
		return
	hp -= n
	if hp <= 0:
		hp = 0
		frozen = true
		died.emit()
		return
	ghost = 1.1
	combo = 0
	stuck = false
	lunge = 0.0
	wind = 0.0
	dash = 0.0
	var away = (global_position - from) * Vector3(1, 0, 1)
	if away.length() < 0.1:
		away = -look
	vel = away.normalized() * 7.0 + Vector3.UP * 7.0
	Snd.play("hurt")
	Fx.number(global_position, n, Color("ff6b5e"), 1.2)
	Fx.red()
	Fx.time_out(70)
	Fx.bump(0.8)

func _process(dt):
	if lunge > 0.0 or dash > 0.0 or diving:
		if vel.length() > 1.0:
			squash_n = vel.normalized()
		squash = lerp(squash, -0.32, 25 * dt)
		squash_v = 0.0
	elif wind > 0.0:
		squash = lerp(squash, 0.3, 30 * dt)
		squash_v = 0.0
	elif not stuck:
		squash_v += (-squash * 420.0 - squash_v * 16.0) * dt
		squash = clamp(squash + squash_v * dt, -0.4, 0.55)
	var tall = 1.0 - squash
	var wide = 1.0 / sqrt(max(tall, 0.3))
	pic.squish = Vector2(wide, tall)
	if abs(squash_n.y) < 0.5:
		pic.squish = Vector2(tall, wide)
	pic.position.y = -R * clamp(squash, 0.0, 1.0) * 0.8
	draw_me(dt)
	ghosts(dt)

	var p = get_global_transform_interpolated().origin
	var q = PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 30.0, 1 | 4)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	blob.visible = not hit.is_empty()
	if hit:
		blob.global_position = hit.position + Vector3.UP * 0.03
		blob.global_basis = Basis.from_scale(Vector3.ONE * clamp(1.15 - (p.y - hit.position.y) * 0.05, 0.4, 1.1))

func draw_me(dt):
	var want = look
	var side = Vector3(vel.x, 0, vel.z)
	if Dim.flat:
		side.z = 0
	var s = steer()
	if s.length() < 0.2 and side.length() > 1.5:
		want = side
	if is_instance_valid(target) and not frozen:
		var to_it = (target.middle() - global_position) * Vector3(1, 0, 1)
		if lunge > 0.0 or wind > 0.0 or s.dot(to_it) > 0.0 or (s.length() < 0.2 and side.length() < 1.5):
			want = to_it
	if is_instance_valid(rimmy) and rimmy.visible:
		# only turn to him while he talks, or when you've stopped. moving always wins
		var idle = s.length() < 0.2 and side.length() < 1.0
		if Talk.open or (idle and (not rimmy.follow or rimmy.bubble.visible)):
			var to = (rimmy.global_position - global_position) * Vector3(1, 0, 1)
			if to.length_squared() > 0.04:
				want = to
	var a = atan2(want.x, want.z)
	if Dim.flat:
		a = 1.0 * sign(want.x + 0.001)
	face = lerp_angle(face, a, 14 * dt)
	var cam = get_viewport().get_camera_3d()
	var round_y = 0.0
	if cam:
		round_y = cam.global_rotation.y
	var way = int(round(wrapf(face - round_y, 0.0, TAU) / TAU * 8.0)) % 8
	blink -= dt
	if blink < 0.0:
		blink = randf_range(1.6, 4.5)
	var row = ["a", "b", "c", "b"][int(Time.get_ticks_msec() / 130.0) % 4]
	if blink < 0.1:
		row = "blink"
	if squash > 0.3 or held:
		row = "squash" if squash > 0.3 else "hot"
	if lunge > 0.0 or diving or spinning > 0.0 or dash > 0.0 or wind > 0.0:
		row = "hot"
	if stuck and stuck_t < 0.13:
		row = "glint"
	pic.animation = row
	pic.frame = way
	if not spin_tw or not spin_tw.is_running():
		flip = move_toward(flip, 0.0, dt * 16.0)
	pic.lean = flip
	if vel.x > 0:
		pic.lean = -flip
	if held_by:
		pic.lean = sin(Time.get_ticks_msec() * 0.03) * (0.08 + mash * 0.3)
	if Dim.flat:
		pic.lean += clamp(-vel.x * 0.03, -0.3, 0.3)
	elif (dash > 0.0 or lunge > 0.0) and cam:
		pic.lean += clamp(-vel.dot(cam.global_basis.x) * 0.02, -0.3, 0.3)
	pic.visible = ghost <= 0.0 or frozen or fmod(ghost, 0.14) > 0.05 or lunge > 0.0
	glow.light_energy = lerp(glow.light_energy, 1.6 if row == "hot" else 0.7, 10 * dt)

func ghosts(dt):
	var fast = lunge > 0.0 or diving or spinning > 0.0 or chain > 1 or dash > 0.0
	var stamping = fast and pic.visible and not Set.reduce_motion
	stamp_t = stamp_t - dt if stamping else 0.0
	if stamping and stamp_t <= 0.0:
		stamp_t = maxf(stamp_t + 0.05, 0.0)
		var g = trail[stamp_i]
		stamp_age[stamp_i] = 0.0
		stamp_i = (stamp_i + 1) % trail.size()
		var at = get_global_transform_interpolated().origin + Vector3.UP * pic.position.y
		var cam = get_viewport().get_camera_3d()
		if cam:
			at -= cam.global_basis.z * 0.06
		g.global_position = at
		g.animation = pic.animation
		g.frame = pic.frame
		g.squish = pic.squish
		g.lean = pic.lean
		g.flip_h = pic.flip_h
		g.show()
	for i in trail.size():
		var g = trail[i]
		if not g.visible:
			continue
		stamp_age[i] += dt
		var k = stamp_age[i] / 0.22
		if k >= 1.0:
			g.hide()
			continue
		g.tint = Color(0.3, 0.55, 1.0, 0.6 * (1.0 - k) * (1.0 - k))
