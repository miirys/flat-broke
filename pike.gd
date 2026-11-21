extends Bones

# rush, chop, rush. spins too once theres room to spin

signal half
signal beaten

var plan = "rush"
var dir = Vector3.ZERO
var turns = 0
var deep = false
var waiting = true
var chopped = false

func plates():
	super()
	plate.text = ""
	bar.mesh.size = Vector2.ZERO

func ready_to_fight():
	return not waiting and not ball.frozen

func think(dt):
	if waiting or ball.frozen:
		if hp > 0:
			play("2H_Melee_Idle", 0.3)
			turn(to_ball(), dt, 4.0)
		return Vector3.ZERO
	var d = to_ball()
	match state:
		STAND, CHASE:
			turn(d, dt, 6.0)
			play("Walking_D_Skeletons", 0.2, 1.1)
			if t > (0.9 if deep else 1.2):
				pick(d)
			return d.normalized() * speed if d.length() > 2.5 else Vector3.ZERO
		WINDUP:
			turn(d, dt, 5.0 if t < windup * 0.6 else 0.0)
			if t > windup - 0.34 and not open:
				open = true
				flash = 1.0
				Snd.play("alert")
				Fx.number(middle() + Vector3.UP * tall, "!", Color("ffe45c"), 2.2)
			if t > windup:
				open = false
				start_move(d)
		SWING:
			return swing_it(dt, d)
		REST:
			if t > (1.5 if plan == "rush" else 0.9):
				go(CHASE)
	return Vector3.ZERO

func pick(d):
	turns += 1
	plan = "rush" if turns % 2 == 1 else "chop"
	if deep and turns % 3 == 0:
		plan = "spin"
	if plan == "chop" and d.length() > 7.0:
		plan = "rush"
	windup = {"rush": 0.95, "chop": 0.8, "spin": 0.85}[plan]
	go(WINDUP)
	play({"rush": "Blocking", "chop": "2H_Melee_Attack_Chop", "spin": "2H_Melee_Attack_Spin"}[plan], 0.15, 0.6)

func start_move(d):
	chopped = false
	go(SWING)
	dir = d.normalized()
	if plan == "rush":
		play("Running_A", 0.1, 1.6)
		Snd.play("rumble", 1.4, -4.0)
	elif plan == "spin":
		play("2H_Melee_Attack_Spin", 0.1, 1.2)

func swing_it(dt, d):
	match plan:
		"rush":
			touch_hurt(1.9, 20)
			var v = dir * (13.0 if not deep else 15.0)
			if t > 0.12 and is_on_wall() or t > 1.5:
				Fx.bump(0.9)
				Snd.play("hard", 0.7)
				Fx.bits(middle() + dir * 1.2, Color("b9a98c"), 16, 7.0)
				play("Hit_B", 0.1, 0.5)
				go(REST)
			return v
		"chop":
			if t > 0.12 and not chopped:
				chopped = true
				Snd.play("hard", 0.8)
				Fx.bump(0.8)
				ring()
			if t > 0.6:
				go(REST)
		"spin":
			touch_hurt(2.7, 16)
			if t > 1.9:
				go(REST)
			return d.normalized() * 5.0
	return Vector3.ZERO

func touch_hurt(far, n):
	if ball.global_position.distance_to(middle()) < far:
		ball.hurt(n, global_position)

# flat ring along the floor, be in the air
func ring():
	var r = MeshInstance3D.new()
	r.mesh = TorusMesh.new()
	r.mesh.inner_radius = 0.86
	r.mesh.outer_radius = 1.0
	r.mesh.rings = 28
	r.mesh.ring_segments = 6
	r.material_override = StandardMaterial3D.new()
	r.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r.material_override.albedo_color = Color("ffb454")
	get_parent().add_child(r)
	r.global_position = global_position + Vector3.UP * 0.25
	r.add_to_group("rings")
	var t2 = r.create_tween()
	t2.tween_method(grow.bind(r), 1.0, 11.0, 1.0)
	t2.tween_callback(r.queue_free)

func grow(s, r):
	r.scale = Vector3(s, 1.0, s)
	var d = ball.global_position - r.global_position
	if abs(Vector2(d.x, d.z).length() - s) < 0.6 and d.y < 0.75:
		ball.hurt(15, global_position)

func take(who):
	var above = who.global_position.y > middle().y + tall * 0.55
	if open:
		open = false
		Snd.play("parry")
		lose(who, 28 + min(who.combo, 5), true)
		go(REST)
		play("Hit_B", 0.05, 0.7)
		return "parry"
	if state in [REST, HURT] or above or plan == "chop" and state == SWING:
		Snd.play("hit", randf_range(0.9, 1.05))
		lose(who, 8 + min(who.combo, 5) + randi() % 3, false)
		return "hit"
	Snd.play("clang", 0.8)
	Fx.number(middle(), "block", Color("aab4c8"))
	return "block"

func lose(_who, n, big):
	if hp <= 0:
		return
	var was = hp
	hp -= n
	flash = 1.0
	Fx.number(middle() + Vector3.UP * tall * 0.6, n, Color("ffe45c") if big else Color.WHITE, 1.8 if big else 1.2)
	if was > full / 2.0 and hp <= full / 2.0:
		hp = int(full / 2.0)
		waiting = true
		half.emit()
	elif hp <= 0:
		hp = 0
		waiting = true
		open = false
		go(STAND)
		beaten.emit()
