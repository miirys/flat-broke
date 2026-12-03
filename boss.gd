extends Node3D
class_name Boss

signal half
signal beaten
signal view(flat)
signal notice(words)

const MARK = preload("res://fx/boss_mark.tscn")
const SHOT = preload("res://fx/boss_shot.tscn")

enum {READY, TELL, MOVE, REST, DONE}

@export var title = ""
@export var full = 320
@export var girth = 0.6
@export var tall = 1.6
@export var waiting = false
@export var mid = Vector3.ZERO
@export var reach = Vector2(16.7, 4.6)

var hp = 0
var phase = 0
var state = READY
var move = ""
var t = 0.0
var turn = 0
var wind = 1.0
var active = 0.5
var rest = 2.0
var aim = Vector3.ZERO
var home = Vector3.ZERO
var center = Vector3.ZERO
var face = Vector3.RIGHT
var open = false
var marked = false
var landed = false
var hits = 0
var mark
var ball
var effects = []
var warnings = []

@onready var pic = $pic
@onready var anim = $anim

func _ready():
	home = global_position
	ball = get_tree().get_first_node_in_group("helmet")
	again()

func again():
	clear_fx()
	global_position = home
	reset_physics_interpolation()
	hp = full
	phase = 0
	turn = 0
	move = ""
	go(READY)
	t = -1.0
	pose("idle")

func _physics_process(dt):
	if waiting or ball.frozen or state == DONE:
		return
	t += dt
	match state:
		READY:
			if ready_move(dt) and t >= 0.5:
				pick()
		TELL:
			tell(dt)
			if t >= wind:
				go(MOVE)
				cast()
		MOVE:
			act(dt)
			if state == MOVE and t >= active:
				recover()
		REST:
			if t >= rest:
				go(READY)
				pose("idle")

func go(s):
	state = s
	t = 0.0
	open = false
	marked = false
	landed = false
	hits = 0
	mark = null
	for w in warnings:
		if is_instance_valid(w):
			w.queue_free()
	warnings.clear()

func ready_move(_dt):
	return true

func pick():
	pass

func tell(_dt):
	pass

func cast():
	pass

func act(_dt):
	pass

func weakness():
	return state == REST

func recover():
	go(REST)
	recover_pose()

func recover_pose():
	pose("hurt")

func cue(n, look, noise, wind_up, how_long, rest_for):
	go(TELL)
	move = n
	wind = wind_up
	active = how_long
	rest = rest_for
	aim = floor_at(ball.global_position)
	center = floor_at(global_position)
	face = (aim - center).normalized()
	if face == Vector3.ZERO:
		face = Vector3.RIGHT
	pic.flip_h = face.dot(get_viewport().get_camera_3d().global_basis.x) < 0
	pose(look)
	if noise != "":
		Snd.play(noise, 0.9, -4.0)

func pose(n, rate = 1.0):
	pic.stop()
	pic.play(n, rate)

func floor_at(p):
	p.y = home.y
	if Dim.flat:
		p.z = Dim.lane
	return p

func keep(p):
	p.x = clampf(p.x, mid.x - reach.x, mid.x + reach.x)
	p.z = clampf(p.z, mid.z - reach.y, mid.z + reach.y)
	return p

func feet():
	return floor_at(ball.global_position)

func flash():
	anim.stop()
	anim.play("flash")
	Snd.play("alert", 1.0, -8.0)

func parry_window():
	if not open and t >= wind - (0.4 if Set.easy else 0.28):
		open = true
		flash()

func spawn(scene, at):
	var o = scene.instantiate()
	add_child(o)
	o.top_level = true
	o.global_position = at
	o.reset_physics_interpolation()
	effects.append(o)
	return o

func circle(at, size):
	mark = spawn(MARK, at + Vector3.UP * 0.055)
	mark.circle(size)
	warnings.append(mark)
	return mark

func lane_mark(from, to, wide):
	var m = spawn(MARK, from + Vector3.UP * 0.055)
	m.line(from, to, wide)
	warnings.append(m)

func shot(kind, at, vel, n, back = 0):
	spawn(SHOT, at).start(self, kind, vel, n, back)

func clear_fx():
	for o in effects:
		if is_instance_valid(o):
			o.queue_free()
	effects.clear()

func impact(at, pitch = 0.8):
	Snd.play("hard", pitch)
	Fx.bump(0.65)
	Fx.bits(at, Color("d98558"), 9, 5.0)
	get_tree().call_group("rimmy", "squash", at)

func hurt(n, from):
	if not landed and ball.ghost <= 0.0:
		landed = true
		ball.hurt(n, from)

func disk(at, radius, high, n):
	if feet().distance_to(floor_at(at)) <= radius and ball.global_position.y - at.y < high:
		hurt(n, at)

func sweep(from, to, wide, high, n):
	if feet().distance_to(Geometry3D.get_closest_point_to_segment(feet(), from, to)) <= wide and ball.global_position.y - from.y < high:
		hurt(n, from)

func middle():
	return global_position + Vector3.UP * tall

func can_hit():
	return hp > 0 and not waiting and (open_now() or weakness())

func open_now():
	return state == TELL and open

func take(who):
	if not can_hit():
		return "block"
	if open_now():
		recover()
		lose(who, 24, true)
		Snd.play("parry")
		return "parry"
	if not weakness():
		return "block"
	lose(who, 10 + mini(who.chain, 4) + mini(who.combo, 4), false)
	return "hit"

func shocked(who):
	if weakness() and can_hit():
		lose(who, 16, false)

func whacked(who):
	if weakness() and can_hit():
		lose(who, 8, false)

func returned(who, n):
	if hp <= 0 or waiting:
		return
	recover()
	lose(who, n, true)

func thresholds():
	return [0.5]

func lose(who, n, big):
	if hp <= 0 or waiting:
		return
	if who and who.has_method("oomph"):
		n = who.oomph(n)
	var cuts = thresholds()
	var next = roundi(full * cuts[phase]) if phase < cuts.size() else 0
	var was = hp
	hp = maxi(next, hp - n)
	hits += 1
	Fx.number(middle() + Vector3.UP * 0.8, was - hp, Color("f2a63b") if big else Color("fff2b8"))
	Snd.play("hit", 0.8 if big else 1.0)
	anim.stop()
	anim.play("hit")
	if hp == 0:
		go(DONE)
		clear_fx()
		finish_pose()
		beaten.emit()
	elif hp == next:
		phase += 1
		turn = 0
		go(READY)
		t = -1.1
		clear_fx()
		change_phase()
		if phase == 1:
			half.emit()
	else:
		took_hit()

func took_hit():
	pass

func change_phase():
	pass

func finish_pose():
	pose("hurt")
