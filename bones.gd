extends CharacterBody3D
class_name Bones

@export var title = "leftover"
@export var hp = 40
@export var speed = 2.6
@export var reach = 2.2
@export var dmg = 12
@export var girth = 0.5
@export var tall = 1.0
@export var sight = 9.0
@export var windup = 0.7
@export var asleep = false

enum {SLEEP, WAKE, STAND, CHASE, WINDUP, SWING, REST, HURT, DEAD}

signal fell

static var rattled = 0
var state = STAND
var t = 0.0
var full = 40
var ball
var home = Vector3.ZERO
var pushed = Vector3.ZERO
var open = false
var side = 1.0

@onready var pic = $pic
@onready var bar = $bar

func _ready():
	full = hp
	home = global_position
	ball = get_tree().get_first_node_in_group("helmet")
	if asleep:
		go(SLEEP)
		pic.play("wake")
		pic.stop()
	setup()

func setup():
	pass

func go(s):
	state = s
	t = 0.0

func middle():
	return global_position + Vector3.UP * tall

func can_hit():
	return state != DEAD and state != SLEEP

func open_now():
	return open

func to_ball():
	return (ball.global_position - global_position) * Vector3(1, 0, 1)

func turn(d):
	if d.length() < 0.1:
		return
	var x = get_viewport().get_camera_3d().global_basis.x.dot(d)
	if abs(x) > 0.15:
		side = sign(x)
	pic.flip_h = side < 0

func _physics_process(dt):
	t += dt
	if state != DEAD and global_position.y < get_parent().dead_below:
		global_position = home
		velocity = Vector3.ZERO
		return
	var v = Vector3.ZERO
	match state:
		SLEEP:
			if to_ball().length() < sight and abs(ball.global_position.y - global_position.y) < 4.0:
				go(WAKE)
				pic.play("wake")
				Snd.play("bones", 0.8, -4.0)
		WAKE:
			if not pic.is_playing():
				go(CHASE)
		DEAD:
			pass
		HURT:
			if t > 0.4:
				go(CHASE)
		_:
			v = think(dt)
	pushed = pushed.lerp(Vector3.ZERO, 5 * dt)
	velocity.x = v.x + pushed.x
	velocity.z = v.z + pushed.z
	velocity.y -= 24.0 * dt
	if Dim.flat:
		velocity.z = (Dim.lane - global_position.z) * 6.0
	move_and_slide()

func sees():
	return to_ball().length() < sight and not ball.frozen

func think(dt):
	var d = to_ball()
	match state:
		STAND:
			pic.go("idle")
			if sees():
				go(CHASE)
		CHASE:
			turn(d)
			if ball.frozen or d.length() > sight * 1.6:
				pic.go("idle")
			elif d.length() < reach * 0.85:
				go(WINDUP)
				open = false
				pic.again("up")
			else:
				pic.go("walk")
				return d.normalized() * speed
		WINDUP:
			turn(d)
			if t > windup - (0.42 if Set.easy else 0.3) and not open:
				flash()
			if t > windup:
				open = false
				go(SWING)
				pic.again("cut")
				swing()
		SWING:
			if t > 0.4:
				go(REST)
		REST:
			pic.go("idle")
			if t > 0.6:
				go(CHASE)
	return Vector3.ZERO

func flash():
	open = true
	pic.hit = 0.6
	if Time.get_ticks_msec() - rattled > 120:
		rattled = Time.get_ticks_msec()
		Snd.play("bones", randf_range(1.2, 1.4), -10.0)
	if ball.target != self:
		Fx.number(middle() + Vector3.UP * tall, "!", Color("f2a63b"), 1.2)

func swing():
	Snd.play("lunge", 0.7, -8.0)
	var d = to_ball()
	if d.length() < reach + 0.4 and abs(ball.global_position.y - middle().y) < tall + 0.8 and ball.can_see(middle()):
		ball.hurt(dmg, global_position)

func take(who):
	if open:
		open = false
		lose(who, 30 + who.combo * 2, true)
		Snd.play("parry")
		return "parry"
	lose(who, 10 + who.combo * 2 + randi() % 4, false)
	Snd.play("hit", randf_range(0.95, 1.1) + who.combo * 0.04)
	return "hit"

func shocked(who):
	lose(who, 10 + randi() % 4, false)

func whacked(who):
	lose(who, 8 + randi() % 3, false)

func lose(who, n, big):
	if state == DEAD:
		return
	if who.has_method("oomph"):
		n = who.oomph(n)
	hp -= n
	pic.hit = 1.0
	Fx.number(middle() + Vector3.UP * tall * 0.6, n, Color("f2a63b") if big else Color("fff2b8"), 1.5 if big else 1.0)
	var away = (global_position - who.global_position) * Vector3(1, 0, 1)
	pushed = away.normalized() * (9.0 if big else 5.0)
	if hp <= 0:
		die()
	elif big or state != WINDUP:
		go(HURT)
		open = false
		pic.again("ouch")

func die():
	go(DEAD)
	open = false
	remove_from_group("foes")
	collision_layer = 0
	bar.hide()
	pic.again("die")
	if not pic.sprite_frames.has_animation("die"):
		Fx.bits(middle(), Color("b8a583"), 10, 4.0)
		create_tween().tween_property(pic, "tint:a", 0.0, 0.4)
	Snd.play("bones")
	fell.emit()
	await get_tree().create_timer(1.4, false).timeout
	queue_free()

func _process(_dt):
	bar.visible = hp < full and state != DEAD and global_position.distance_to(ball.global_position) < 13.0
	bar.set_instance_shader_parameter("left", clamp(float(hp) / full, 0.0, 1.0))
