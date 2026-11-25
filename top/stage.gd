extends Node2D

@onready var rooms = [$Arrival, $Jars, $Bell, $Tags, $Vault]
@onready var hero = $Helmet
@onready var boss = $Bailiff
@onready var camera = $Camera
@onready var scroll = $Scroll
@onready var hud = $Ink/HP
@onready var boss_hud = $Ink/Boss
@onready var note = $Ink/Note

func setup(cellar, index, talked):
	for i in rooms.size():
		rooms[i].cellar = cellar
		rooms[i].index = i
		if i < index or (i == 0 and talked):
			rooms[i].open(true)
	if index > 0:
		rooms[index].latch()
	hero.position = Vector2(index * 256 + (33 if index > 0 else 40), 72)
	camera.position = Vector2(128 + 256 * index, 72)
	camera.reset_physics_interpolation()
	hero.reset_physics_interpolation()
	hero.still = cellar.settings and cellar.settings.reduce_motion
	boss.cellar = cellar
	boss.room = rooms[4]
