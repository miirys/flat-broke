extends Node2D

const COIN = preload("res://top/coin.tscn")
const LOCK = preload("res://top/lock.tscn")
const INK = Color("#0a0820")
const STONE = Color("#525679")
const GOLD = Color("#f2a63b")
const MAX_HP = 30

var cellar
var room
var home = Vector2.ZERO
var hp = MAX_HP
var phase = 1
var turn = 0
var rounds = 0
var mode = "rest"
var attack = ""
var left = 1.0
var total = 1.0
var aim = Vector2.LEFT
var target = Vector2.ZERO
var bite = Vector2i(-1, -1)
var bitten = Vector2.ZERO
var streak = 0.0
var aim_hit = false
var ready_lock = false
var coins = []
var locks = []
var opened = 0

@onready var art = $Art
@onready var lid = $Lid

func _ready():
	home = position
	art.play("shut")

func step(dt, hero):
	left -= dt
	streak = maxf(0, streak - dt)
	for i in range(coins.size() - 1, -1, -1):
		if not coins[i].step(dt, hero, self):
			coins[i].queue_free()
			coins.remove_at(i)
	if cellar.dead:
		return
	match mode:
		"rest":
			if left <= 0.0:
				if ready_lock:
					throw_locks()
				else:
					windup(hero)
		"tell":
			if left <= 0.0:
				attack_now()
		"strike":
			strike(dt, hero)
			if left <= 0.0:
				rest()
		"back":
			position = position.move_toward(home, 160 * dt)
			if position == home:
				change("rest", 0.65)
		"locks":
			for lock in locks.duplicate():
				lock.step(dt, hero, self)
				if mode != "locks":
					break
			if left <= 0.0:
				clear_locks()
				change("rest", 0.55)
		"open":
			if hero.strikes(self, 17.0):
				wounded(hero)
			elif left <= 0.0:
				lid.play("close")
				Snd.play("clang", 0.67, -8)
				change("rest", 0.65)
	queue_redraw()

func change(next, time):
	mode = next
	left = time
	total = time

func windup(hero):
	var order = ["lunge", "chain", "coins", "chain"]
	if phase == 2:
		order = ["coins", "chain", "lunge", "coins"]
	elif phase == 3:
		order = ["floor", "chain", "floor", "coins", "lunge"]
	attack = order[turn % order.size()]
	turn += 1
	ready_lock = turn % (3 if phase == 1 else 4) == 0
	aim = position.direction_to(hero.position)
	if aim == Vector2.ZERO:
		aim = Vector2.LEFT
	target = home + aim * minf(83.0, position.distance_to(hero.position) + 14.0)
	target.x = clampf(target.x, home.x - 100.0, home.x + 100.0)
	target.y = clampf(target.y, 27.0, 117.0)
	if attack == "floor":
		var safe = []
		for x in range(1, 15):
			safe.append(Vector2i(x, 4))
		for x in [2, 13]:
			for y in range(1, 8):
				safe.append(Vector2i(x, y))
		safe.append(Vector2i(7, 3))
		safe.append(Vector2i(8, 3))
		bite = room.bite(hero.position, safe)
		if bite.x < 0 or room.pits.size() >= 10:
			attack = "chain"
	lid.play("warn")
	change("tell", 0.92 if phase == 1 else 0.78)
	match attack:
		"lunge": Snd.play("lunge", 0.72, -5)
		"chain": Snd.play("chain", 0.7, -4)
		"coins": Snd.play("pick", 0.64, -6)
		"floor": Snd.play("rumble", 1.35, -7)

func attack_now():
	aim_hit = false
	match attack:
		"lunge":
			Snd.play("lunge", 1.17)
			art.play("snap")
			change("strike", 0.42)
		"chain":
			Snd.play("chain", 1.25)
			art.play("gape")
			change("strike", 0.54)
		"coins":
			Snd.play("bolt", 1.3, -3)
			art.play("snap")
			for i in coin_fan():
				var coin = COIN.instantiate()
				var way = aim.rotated(i * 0.37)
				coin.position = position + way * 15.0
				coin.speed = way * (89.0 + phase * 9.0)
				coin.left = 3.0
				get_parent().add_child(coin)
				coins.append(coin)
			change("strike", 0.56)
		"floor":
			bitten = room.tile_center(bite)
			room.eat(bite)
			streak = 0.46
			Snd.play("grab", 0.72)
			art.play("gape")
			change("strike", 0.67)

func strike(dt, hero):
	if attack == "lunge":
		position = position.move_toward(target, dt * 230.0)
		if not aim_hit and hero.position.distance_to(position) < 16.0:
			aim_hit = true
			cellar.take_hit(20, position)
	elif attack == "chain":
		var tip = position + aim.rotated(sweep()) * 58.0
		var edge = Geometry2D.get_closest_point_to_segment(hero.position, position, tip)
		if not aim_hit and edge.distance_to(hero.position) < 8.0:
			aim_hit = true
			cellar.take_hit(15, position)

func rest():
	art.play("shut")
	if position != home:
		change("back", 0.8)
	else:
		change("rest", 0.64)

func throw_locks():
	ready_lock = false
	rounds += 1
	var row = 56 if (rounds + phase) % 2 else 88
	for spot in [Vector2(-93, row - home.y), Vector2(93, row - home.y)]:
		put_lock(spot)
	if phase > 1:
		put_lock(Vector2(38 if rounds % 2 else -38, 33))
	lid.play("rattle")
	Snd.play("gate", 1.2)
	change("locks", 10.0 if phase == 1 else 8.5)

func put_lock(offset):
	var lock = LOCK.instantiate()
	lock.position = home + offset
	get_parent().add_child(lock)
	locks.append(lock)

func clear_locks():
	for lock in locks:
		lock.queue_free()
	locks.clear()

func unlock(power):
	if mode != "locks":
		return
	clear_locks()
	Snd.play("hard", 1.13)
	lid.play("open")
	change("open", 3.15 + 0.25 * power)
	opened += 1

func wounded(hero):
	hero.hit_stop = 0.085
	hero.stop()
	var old_phase = phase
	hp = maxi(0, hp - 3 - hero.banks)
	phase = 3 if hp <= 15 else (2 if hp <= 21 else 1)
	for coin in coins:
		coin.queue_free()
	coins.clear()
	if hp == 0:
		lid.play("dead")
		change("dead", 1.0)
		cellar.beat()
	elif old_phase != phase:
		turn = 0
		ready_lock = false
		lid.play("rattle")
		Snd.play("chain", 0.77)
		change("rest", 1.6)
	else:
		Snd.play("hit", 0.8)
		lid.play("close")
		change("rest", 1.0)

func coin_fan():
	var spread = 1 if phase == 1 else 2
	return range(-spread, spread + 1)

func sweep():
	return lerpf(-1.25, 1.25, 1.0 - left / total)

func hint():
	match mode:
		"locks": return "bank a padlock off the wall"
		"open": return "mouth open   headbutt"
		"tell":
			if attack == "floor":
				return "off the cracked tile"
	return "watch the floor" if phase == 3 else "bailiff"

func _draw():
	if mode == "tell":
		match attack:
			"floor":
				var corner = room.tile_center(bite) - position - Vector2(8, 8)
				draw_rect(Rect2(corner, Vector2(16, 16)), GOLD, false)
				draw_polyline(PackedVector2Array([corner + Vector2(2, 4), corner + Vector2(8, 7), corner + Vector2(6, 10), corner + Vector2(12, 14)]), GOLD)
			"lunge":
				var end = target - position
				var way = end.normalized()
				var side = way.orthogonal() * 12.0
				for i in range(1, int(end.length() / 5.0)):
					var point = way * i * 5.0
					draw_rect(Rect2(point.round(), Vector2(2, 2)), GOLD)
					if i % 2 == 0:
						draw_rect(Rect2((point + side).round(), Vector2(2, 2)), STONE)
						draw_rect(Rect2((point - side).round(), Vector2(2, 2)), STONE)
			"chain":
				for i in 11:
					var point = aim.rotated(lerpf(-1.25, 1.25, i / 10.0)) * 58.0
					draw_rect(Rect2(point.round(), Vector2(2, 2)), GOLD)
			"coins":
				for i in coin_fan():
					var point = aim.rotated(i * 0.37) * 22.0
					draw_rect(Rect2(point.round(), Vector2(3, 3)), GOLD)
	elif mode == "strike" and attack == "chain":
		var way = aim.rotated(sweep())
		for i in range(2, 12):
			var point = (way * i * 5.0).round()
			draw_rect(Rect2(point - Vector2.ONE, Vector2(5, 4)), INK)
			draw_rect(Rect2(point, Vector2(3, 2)), GOLD if i % 2 == 0 else STONE)
	if streak > 0.0:
		var point = (bitten - position).lerp(Vector2.ZERO, 1.0 - streak / 0.46).round()
		draw_rect(Rect2(point - Vector2(3, 3), Vector2(7, 7)), STONE)
		draw_rect(Rect2(point + Vector2(-2, 1), Vector2(6, 2)), INK)
