extends Boss

const LEFTOVER = preload("res://leftover.tscn")
const WAVE = preload("res://fx/boss_wave.tscn")
const CHALK = preload("res://fx/pike_tell.tscn")

const FLAT = ["chop", "rush", "leap", "axe"]
const DEEP = ["spin", "call", "leap", "spin", "rush", "axe"]
var deep = false
var called = false
var feinted = false
var chopped = false
var from = Vector3.ZERO

@onready var blob = $blob

func _ready():
	full = roundi(full * 0.5)
	super()

func _physics_process(dt):
	super(dt)
	blob.global_position = floor_at(global_position) + Vector3.UP * 0.03
	blob.scale = Vector3.ONE * clampf(1.0 - (global_position.y - home.y) * 0.15, 0.5, 1.0)
	var k = face.dot(get_viewport().get_camera_3d().global_basis.x)
	if absf(k) > 0.1:
		pic.flip_h = k < 0.0

func again():
	super()
	deep = false
	feinted = false
	called = false

func ready_move(dt):
	var d = feet() - global_position
	if d.length() <= 4.1 or t >= 2.0:
		if pic.animation == "walk":
			pose("idle")
		return true
	if pic.animation != "walk":
		pose("walk")
	face = d.normalized()
	global_position += d.normalized() * (4.8 if deep else 4.1) * dt
	global_position = keep(global_position)
	return false

func pick():
	var list = DEEP if deep else FLAT
	var next = list[turn % list.size()]
	turn += 1
	if next == "call" and called:
		next = "chop"
	if deep and hp <= full * 0.22 and (not feinted or next == "rush"):
		feinted = true
		next = "feint"
	chopped = false
	match next:
		"rush", "feint":
			cue(next, "rush", "scrape", 1.05 if next == "feint" else 0.85, 0.68, 2.15)
			pic.pause()
		"chop":
			cue(next, "up", "scrape", 1.15, 0.33, 2.6)
		"stamp":
			cue(next, "leap", "step", 0.8, 0.35, 2.0)
		"call":
			called = true
			cue(next, "call", "bones", 1.1, 0.35, 2.4)
		"leap":
			cue(next, "kneel", "rumble", 0.91, 0.57, 2.25)
		"spin":
			cue(next, "spin", "spin", 0.92, 1.25, 2.2)
		"axe":
			cue(next, "up", "scrape", 1.05, 1.35, 2.05)

func tell(_dt):
	if not marked and t > wind * 0.55:
		marked = true
		aim = feet()
		var d = aim - center
		if d.length() > 0.12:
			face = d.normalized()
		match move:
			"rush", "feint":
				scrape(center, rush_end(), 1.15, "rush")
			"chop":
				scrape(center, center + face * 2.9, 1.3, "chop")
			"leap":
				ring_mark(aim, 2.65, "leap")
			"stamp":
				ring_mark(center, 1.0, "leap")
			"spin":
				ring_mark(center, 3.15, "spin")
	if marked and t >= wind - 0.2:
		for w in warnings:
			w.dig()
	if move == "feint" and t > 0.63 and pic.animation != "up":
		go_feint()
	if move == "feint":
		parry_window()

func scrape(from, to, wide, kind):
	var m = spawn(CHALK, from + Vector3.UP * 0.055)
	m.lane(from, to, wide, kind)
	warnings.append(m)

func ring_mark(at, size, kind):
	mark = spawn(CHALK, at + Vector3.UP * 0.055)
	mark.ring(size, kind)
	warnings.append(mark)

func go_feint():
	for w in warnings:
		w.queue_free()
	warnings.clear()
	center = floor_at(global_position)
	face = center.direction_to(feet())
	scrape(center, center + face * 2.9, 1.3, "chop")
	pose("up")
	Snd.play("clang")

func rush_end():
	var s = 9.2
	if absf(face.x) > 0.01:
		s = minf(s, (mid.x + signf(face.x) * reach.x - center.x) / face.x)
	if absf(face.z) > 0.01:
		s = minf(s, (mid.z + signf(face.z) * reach.y - center.z) / face.z)
	return center + face * maxf(s, 0.0)

func cast():
	from = global_position
	match move:
		"rush":
			pose("rush", 1.4)
			Snd.play("rumble")
		"chop", "feint":
			pose("cut", 1.4)
			pic.frame = 1
		"stamp":
			pose("cut")
			spawn(WAVE, center + Vector3.UP * 0.05).start(ball, 14, 9.0, 10.5)
			impact(center)
		"leap":
			pose("leap")
			pic.pause()
			pic.frame = 1
			ring_mark(aim, 2.65, "leap")
			mark.dig()
		"spin":
			pose("spin", 1.1)
			ring_mark(center, 3.15, "spin")
			mark.dig()
		"axe":
			face = center.direction_to(feet())
			pose("cut")
			var at = middle() + face * 0.75
			shot("axe", at, at.direction_to(ball.global_position) * 11.5, 16, 34)
			Snd.play("lunge", 0.8)
		"call":
			for side in [-1, 1]:
				var minion = LEFTOVER.instantiate()
				minion.hp = 20
				minion.ups = 0
				minion.state = minion.CHASE
				var at = center + Vector3(side * 3.2, 0.05, (1.6 if deep else 0.0) * side)
				at = keep(at)
				get_parent().add_child(minion)
				minion.global_position = at
				minion.home = at
				minion.reset_physics_interpolation()
				effects.append(minion)
				Fx.bits(at, Color("b8a583"), 8, 4.0)

func act(dt):
	match move:
		"rush":
			var was = floor_at(global_position)
			global_position = from.lerp(rush_end(), clampf(t / active, 0.0, 1.0))
			sweep(was, floor_at(global_position), 1.15, 1.45, 20)
			if t >= active:
				impact(global_position)
		"chop", "feint":
			if not chopped and pic.frame >= 2:
				chopped = true
				impact(center, 1.0)
				sweep(center, center + face * 2.9, 1.3, 1.8, 17)
		"leap":
			var k = clampf(t / active, 0.0, 1.0)
			global_position = from.lerp(aim, k) + Vector3.UP * sin(k * PI) * 2.5
			pic.frame = 1 if k < 0.4 else (2 if k < 0.85 else 3)
			if t >= active:
				impact(aim)
				spawn(CHALK, aim + Vector3.UP * 0.055).split()
				disk(aim, 2.65, 1.7, 20)
		"spin":
			var d = center - feet()
			if d.length() < 7.0 and not ball.held_by:
				ball.vel += d.normalized() * 17.0 * dt
			disk(center, 3.15, 1.65, 18)

func take(who):
	Snd.play("bounce", 0.55, -3.0)
	return super(who)

func weakness():
	return super() and hits < 2

func recover_pose():
	if pic.animation == "cut" and move in ["chop", "feint"]:
		Snd.play("scrape", 0.7, -4.0)
		pic.pause()
		pic.frame = pic.sprite_frames.get_frame_count("cut") - 1
	else:
		pose("kneel")

func change_phase():
	deep = true
	called = false
	pose("call")

func finish_pose():
	pose("die")
