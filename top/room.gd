extends Node2D

var cellar
var index = 0
var opened = false
var rung = false
var bell_hint = 0.0
var pits = []
var rim
var bell
var foes = []

@onready var stones = $Stone

func _ready():
	rim = get_node_or_null("Rimmy")
	bell = get_node_or_null("Bell")
	foes = $Foes.get_children()
	if bell:
		bell.get_node("Art").play("bell")
	if rim:
		rim.get_node("Art").play("rimmy")

func step(dt, hero):
	for foe in foes:
		foe.step(dt, hero, cellar, self)
	if bell and not rung and hero.strikes(bell, 13.0):
		if hero.banks:
			rung = true
			bell.get_node("Ring").play("ring")
			Snd.play("bell", 0.83)
			open()
		else:
			bell_hint = 2.5
			Snd.play("clang", 1.4, -4)
			hero.stop()
	bell_hint = maxf(bell_hint - dt, 0.0)
	if not opened and index in [1, 3]:
		for foe in foes:
			if not foe.gone and (foe.kind != "pot"):
				return
		open()

func open(quiet = false):
	if opened:
		return
	opened = true
	for y in [3, 4, 5]:
		set_tile(Vector2i(15, y), 0)
	if not quiet:
		Snd.play("gate", 1.2, -6)

func latch():
	for y in [3, 4, 5]:
		set_tile(Vector2i(0, y), 5)

func set_tile(cell, tile):
	stones.set_cell(cell, 0, Vector2i(tile, 0))

func at(point):
	return stones.local_to_map(stones.to_local(point))

func walkable(point):
	var cell = at(point)
	if cell.x < 1 or cell.x > 14 or cell.y < 1 or cell.y > 7 or cell in pits:
		return false
	return stones.get_cell_atlas_coords(cell).x not in [3, 4, 5, 11, 12, 14]

func bite(target, protected_cells):
	var seek = at(target)
	var best = Vector2i(-1, -1)
	var gap = INF
	for x in range(2, 14):
		for y in range(1, 8):
			var cell = Vector2i(x, y)
			if cell in pits or cell in protected_cells:
				continue
			var dist = Vector2(cell - seek).length_squared()
			if dist < gap:
				best = cell
				gap = dist
	return best

func eat(cell):
	pits.append(cell)
	set_tile(cell, 7)

func tile_center(cell):
	return stones.to_global(stones.map_to_local(cell))

func solid_near(point):
	var here = at(point)
	var best = Vector2(33, 72) + position
	var gap = INF
	for y in range(1, 8):
		for x in range(1, 15):
			var cell = Vector2i(x, y)
			var safe = tile_center(cell)
			var dist = Vector2(cell - here).length_squared()
			if dist < gap and walkable(safe):
				best = safe
				gap = dist
	return best
