extends CanvasLayer

const RING = preload("res://fx/ring.tscn")
const SLASH = preload("res://fx/slash.tscn")
const STAR = preload("res://fx/star.tscn")
const BITS = preload("res://fx/bits.tscn")
const NUMBER = preload("res://fx/number.tscn")

var stop_till = 0
var shake = 0.0

func _process(dt):
	shake = max(0.0, shake - dt * 2.5)
	Engine.time_scale = 0.04 if Time.get_ticks_msec() < stop_till else 1.0

func time_out(ms):
	stop_till = max(stop_till, Time.get_ticks_msec() + ms)

func bump(a):
	if Set.shake and not Set.reduce_motion:
		shake = max(shake, a)

func put(scene, at):
	var room = get_tree().get_first_node_in_group("room")
	var n = scene.instantiate()
	room.add_child(n)
	n.global_position = at
	return n

func star(at, size = 2.0):
	if Set.reduce_motion:
		size *= 0.6
	put(STAR, at).start(size)

func ring(at, color, size):
	put(RING, at).start(color, size)

func slash(at, dir, n):
	put(SLASH, at).start(dir, n)

func bits(at, color, n = 10, fast = 6.0):
	var p = put(BITS, at)
	p.amount = n
	p.color = color
	p.initial_velocity_min = fast * 0.4
	p.initial_velocity_max = fast
	p.emitting = true

func number(at, text, color = Color.WHITE, size = 1.0):
	var n = put(NUMBER, at + Vector3(randf_range(-0.3, 0.3), 0.4, 0))
	n.get_node("label").text = str(text)
	n.get_node("label").modulate = color
	n.scale = Vector3.ONE * size

func red():
	$anim.play("hurt_soft" if Set.reduce_motion else "hurt")
