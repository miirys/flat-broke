extends CharacterBody2D

signal banked(times)

@export var pace = 72.0
@export var rush = 222.0

var face = Vector2.DOWN
var dash = Vector2.ZERO
var banks = 0
var left = 0.0
var wait = 0.0
var grace = 0.0
var hit_stop = 0.0
var swing = 0.0
var still = false
var hits = {}
var start = Vector2.ZERO

@onready var art = $Art
@onready var puff = $Puff

func step(dt):
	start = position
	grace = maxf(grace - dt, 0.0)
	art.visible = still or grace <= 0.0 or int(grace * 18.0) % 2 == 0
	swing = maxf(0.0, swing - dt)
	if hit_stop > 0.0:
		hit_stop -= dt
		return
	wait = maxf(wait - dt, 0.0)
	var stick = Input.get_vector("left", "right", "forward", "back")
	if left <= 0.0:
		if stick != Vector2.ZERO:
			face = stick
		if wait <= 0.0 and swing > 0.0:
			swing = 0.0
			dash = face
			left = 0.34
			banks = 0
			hits.clear()
			Snd.play("kick", 1.25, -5)
		else:
			velocity = stick * pace
			move_and_slide()
			pose("walk" if stick != Vector2.ZERO else "idle")
			return
	var wall = move_and_collide(dash * rush * dt)
	if wall:
		bounce(wall.get_normal())
	face = dash
	pose("dash")
	left -= dt
	if left <= 0.0:
		wait = 0.17
		queue_redraw()
	elif banks > 0:
		queue_redraw()

func bounce(normal):
	if banks == 3:
		stop()
		return
	dash = dash.bounce(normal).normalized()
	banks += 1
	hits.clear()
	left = 0.28
	banked.emit(banks)
	Snd.play("bounce", 1.05 + 0.18 * banks, -3)
	puff.global_position = global_position - dash * 6.0
	puff.show()
	$Burst.stop()
	$Burst.play("chips")

func strikes(thing, reach):
	if left <= 0.0 or hits.has(thing):
		return false
	var near = Geometry2D.get_closest_point_to_segment(thing.global_position, start, position)
	if near.distance_to(thing.global_position) > reach:
		return false
	hits[thing] = true
	return true

func stop():
	swing = 0.0
	left = 0.0
	wait = 0.17
	queue_redraw()

func recoil(from):
	stop()
	grace = 0.95
	var push = from.direction_to(position)
	move_and_collide(push * 11.0)

func pose(move):
	var dir = "front"
	if absf(face.x) > 0.25:
		dir = "side"
	elif face.y < 0.0:
		dir = "back"
	art.flip_h = dir == "side" and face.x < 0.0
	art.play(dir + "_" + move)

func _draw():
	if left > 0.0 and banks > 0:
		for i in banks:
			draw_rect(Rect2((-dash * (8 + i * 4)).round(), Vector2(2, 2)), Color("#f2a63b"))
