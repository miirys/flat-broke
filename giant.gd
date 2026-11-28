extends Boss

signal first_bite
signal hat_landed

const HAT = preload("res://fx/giant_hat.tscn")
const BARE = preload("res://sprites/giant_bare.tres")
const HATTED = preload("res://sprites/giant.tres")
const PLANS = [
	["slam", "clap", "breath"],
	["eat", "slam", "eat", "clap"],
	["eat", "slam", "eat", "breath"],
	["slam", "eat"]
]

@export var tiles_path: NodePath
@export var bite_mark_path: NodePath
@onready var palms = [$left, $right]
@onready var tiles = get_node_or_null(tiles_path) if not tiles_path.is_empty() else null

@onready var bite_mark = get_node_or_null(bite_mark_path)

var hand = 0
var from = Vector3.ZERO
var other_from = Vector3.ZERO
var beat = 0
var bites = 0
var brim = null
var brim_jump = false
var eye = false
var chew: Tween

func again():
	if chew:
		chew.kill()
	if bite_mark:
		bite_mark.hide()
	if is_instance_valid(brim):
		brim.queue_free()
	if is_instance_valid(ball) and not ball.bounced.is_connected(off_the_brim):
		ball.bounced.connect(off_the_brim)
	super()
	brim = null
	brim_jump = false
	bites = 0
	eye = false
	pic.sprite_frames = HATTED
	pic.position.y = 3.45
	pose("shut")
	for i in palms.size():
		palms[i].position = hand_home(i)
		palms[i].reset_physics_interpolation()
		palms[i].get_node("pic").play("idle")
	if is_instance_valid(tiles):
		for tile in tiles.get_children():
			tile_on(tile, true)
			tile.get_node("mesh").transform = Transform3D.IDENTITY

func thresholds():
	return [0.5, 0.36, 0.26]

func hand_home(i):
	var reach = 2.85 if phase >= 1 else 3.7
	return Vector3(-reach if i == 0 else reach, 1.28, 1.8)

func ready_move(dt):
	if not ball.bounced.is_connected(off_the_brim):
		ball.bounced.connect(off_the_brim)
	for i in palms.size():
		palms[i].position = palms[i].position.lerp(hand_home(i), 5 * dt)
	return true

func pick():
	eye = false
	beat = 0
	var list = PLANS[phase]
	if not next_tile() and phase > 0:
		list = PLANS[0]
	var next = list[turn % list.size()]
	turn += 1
	hand = 0 if feet().x < 0.0 else 1
	match next:
		"slam":
			cue(next, "shut", "rumble", 1.05, 0.54, 2.75)
			palms[hand].get_node("pic").play("fist")
		"clap":
			cue(next, "roar", "clang", 1.14, 0.58, 2.65)
			for palm in palms:
				palm.get_node("pic").play("slap")
		"breath":
			cue(next, "roar", "rumble", 1.03, 1.0, 2.7)
		"eat":
			cue(next, "roar", "scrape", 1.3, 0.45, 2.75)

func tell(dt):
	if move == "slam" and t < wind - 0.46:
		aim = feet()
		aim.x = clampf(aim.x, -9.0, 9.0)
		aim.z = clampf(aim.z, -4.0, 4.0)
		palms[hand].global_position = palms[hand].global_position.lerp(aim + Vector3.UP * 4.7, 7 * dt)
	if not marked and t >= 0.33:
		marked = true
		match move:
			"slam":
				circle(aim, 2.2)
			"clap":
				aim.x = clampf(aim.x, -4.0, 4.0)
				lane_mark(Vector3(minf(-3.7, aim.x - 1.32), 0, aim.z), Vector3(maxf(3.7, aim.x + 1.32), 0, aim.z), 1.15)
			"breath":
				aim.x = clampf(aim.x * 0.72, -4.5, 4.5)
				lane_mark(Vector3(aim.x, 0, -4.6), Vector3(aim.x, 0, 4.6), 2.35)
			"eat":
				var block = next_tile()
				if block:
					bite_mark.global_position = block.global_position
					bite_mark.show()
					bite_mark.reset_physics_interpolation()
	if move == "slam" and is_instance_valid(mark):
		mark.global_position = aim + Vector3.UP * 0.055

func cast():
	from = palms[hand].global_position
	other_from = palms[1 - hand].global_position
	match move:
		"slam":
			circle(aim, 2.2)
		"eat":
			var tile = next_tile()
			if tile:
				eat(tile)
		"breath":
			Snd.play("rumble", 0.58)
			Fx.bump(0.4)

func act(dt):
	match move:
		"slam":
			var k = clampf(t / 0.38, 0.0, 1.0)
			palms[hand].global_position = from.lerp(aim + Vector3.UP * 1.3, k)
			if beat == 0 and k >= 1.0:
				beat = 1
				impact(aim, 0.63)
				disk(aim, 2.2, 1.45, 22)
		"clap":
			var k = clampf(t / 0.43, 0.0, 1.0)
			var side = -1 if hand == 0 else 1
			palms[hand].global_position = from.lerp(aim + Vector3(side * 1.32, 1.3, 0), k)
			palms[1 - hand].global_position = other_from.lerp(aim + Vector3(-side * 1.32, 1.3, 0), k)
			if k > 0.78:
				sweep(Vector3(minf(-3.7, aim.x - 1.32), 0, aim.z), Vector3(maxf(3.7, aim.x + 1.32), 0, aim.z), 1.15, 1.82, 24)
			if beat == 0 and k >= 1.0:
				beat = 1
				impact(aim, 0.6)
		"breath":
			var d = feet() - floor_at(global_position)
			if absf(feet().x - aim.x) < 2.35:
				ball.vel += d.normalized() * 24.0 * dt
				if t >= 0.44:
					hurt(12, global_position)

func next_tile():
	if not is_instance_valid(tiles):
		return null
	var order = ["tile6", "tile5", "tile0", "tile1"]
	return tiles.get_node(order[bites]) if bites < order.size() else null

func eat(tile):
	var mesh = tile.get_node("mesh")
	var at = global_position + Vector3(0, 2.45, 1.6)
	chew = create_tween()
	chew.tween_property(mesh, "position:x", 0.1, 0.04)
	chew.tween_property(mesh, "position:x", -0.08, 0.04)
	chew.tween_property(mesh, "position:x", 0.0, 0.04)
	chew.tween_callback(bite_mark.hide)
	chew.tween_property(mesh, "global_position", at, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	chew.parallel().tween_property(mesh, "rotation", Vector3(0.25, -0.18, 0.9 if tile.position.x > 0.0 else -0.9), 0.18)
	chew.tween_callback(swallow.bind(tile, at))

func swallow(tile, at):
	tile_on(tile, false)
	pose("shut")
	impact(at, 0.54)
	bites += 1
	if bites == 1:
		first_bite.emit()

func tile_on(tile, on):
	tile.visible = on
	tile.collision_layer = 1 if on else 0

func middle():
	return global_position + Vector3(0, tall + (1.28 if phase >= 3 else 0.0), 1.8)

func weakness():
	var high = 3.8 if phase >= 3 else 1.76
	return super() and eye and hits < 2 and ball.global_position.y >= high and (phase < 3 or brim_jump)

func recover_pose():
	eye = true
	pose("idle")
	flash()
	for palm in palms:
		palm.get_node("pic").play("idle")

func took_hit():
	if hits >= 2:
		eye = false
		pose("shut")

func change_phase():
	eye = false
	pose("shut")
	if phase == 3:
		brim = spawn_hat()
		pose("roar")

func spawn_hat():
	var item = HAT.instantiate()
	add_child(item)
	item.top_level = true
	item.global_position = Vector3(0, 3.65, 0)
	item.get_node("anim").play("fall")
	pic.sprite_frames = BARE
	pic.position.y = 3.38
	return item

func settle_hat():
	if not is_instance_valid(brim) or brim.is_queued_for_deletion():
		return
	brim.get_node("brim").collision_layer = 1
	if is_instance_valid(tiles):
		tile_on(tiles.get_node("tile3"), false)
	Snd.play("hard", 0.8)
	if phase >= 3 and hp > 0:
		rest = 4.8
		recover()
		hat_landed.emit()

func take(who):
	if phase >= 3 and weakness():
		brim_jump = false
		lose(who, 19, true)
		return "hit"
	return super(who)

func off_the_brim(off):
	if is_instance_valid(brim) and off == brim.get_node("brim"):
		brim_jump = true
	elif phase >= 3:
		brim_jump = false

func finish_pose():
	pose("hurt")
