extends Node2D

@export var kind = "rat"
@export var pace = 31.0

var awake = false
var gone = false
var stun = 0.0
var hp = 1

@onready var art = $Art

func _ready():
	hp = 2 if kind == "bone" else 1
	art.play(kind)

func step(dt, hero, cellar, room):
	if gone:
		return
	var gap = global_position.distance_to(hero.position)
	if kind == "tag" and not awake:
		if gap > 41.0:
			return
		awake = true
		Snd.play("scrape", 1.45, -9)
	if hero.strikes(self, 13.0):
		if kind == "bone" and hero.banks == 0:
			Snd.play("clang", 1.2)
			hero.stop()
			stun = 0.30
			$Flash.play("ring")
		else:
			hp -= 1 + hero.banks
			gone = hp <= 0
			Snd.play("flat" if kind == "pot" else "hit", 1.05 + hero.banks * 0.13)
			$Flash.play("break")
			return
	if kind == "pot":
		return
	if stun > 0.0:
		stun -= dt
		return
	var aim = global_position.direction_to(hero.position)
	art.flip_h = aim.x < 0.0
	var next = global_position + aim * pace * dt
	if room.walkable(next):
		global_position = next
	elif room.walkable(Vector2(next.x, global_position.y)):
		global_position.x = next.x
	elif room.walkable(Vector2(global_position.x, next.y)):
		global_position.y = next.y
	if gap < 10.0:
		cellar.take_hit(9 if kind == "rat" else 13, global_position)
