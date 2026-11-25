extends Control

signal done
signal died
signal hurt(amount)

const STAGE = preload("res://top/stage.tscn")
const SCREEN = Vector2(256, 144)

var game
var hp = 100
var room = 0
var busy = false
var dead = false
var won = false
var started = false
var boss_seen = false
var talked = false
var serial = 0
var last_floor = Vector2.ZERO
var stage

@onready var view = $Ink/Paper/Game
@onready var paper = $Ink/Paper
@onready var settings = get_node_or_null("/root/Set")

func _ready():
	stage = $Ink/Paper/Game/Stage
	get_window().size_changed.connect(fit)
	fit()
	alone.call_deferred()

func alone():
	if get_tree().current_scene == self and not started:
		enter(null)

func fit():
	var size_px = Vector2(get_window().size)
	if size_px.x <= 0.0 or size_px.y <= 0.0:
		return
	var fit_scale = maxf(1.0, floorf(minf(size_px.x / SCREEN.x, size_px.y / SCREEN.y)))
	var span = SCREEN * fit_scale
	var logical = get_viewport_rect().size
	var ratio = logical / size_px
	paper.position = ((size_px - span) * 0.5).floor() * ratio
	paper.scale = Vector2.ONE * fit_scale * ratio

func enter(host):
	game = host
	if not is_node_ready():
		await ready
	room = 0
	boss_seen = false
	talked = false
	if started:
		again()
		return
	started = true
	start_room()

func again():
	if not is_node_ready():
		return
	serial += 1
	if won:
		room = 0
		boss_seen = false
		talked = false
	view.remove_child(stage)
	stage.queue_free()
	stage = STAGE.instantiate()
	view.add_child(stage)
	started = true
	start_room()

func start_room():
	hp = 100
	dead = false
	won = false
	busy = false
	stage.setup(self, room, talked)
	last_floor = stage.hero.position
	show_hud()

func _input(event):
	if started and not busy and not won and not dead and not Talk.open:
		if event.is_action_pressed("hit") or event.is_action_pressed("squash"):
			stage.hero.swing = 0.13

func _unhandled_key_input(event):
	if dead and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_viewport().set_input_as_handled()
		again()

func _physics_process(dt):
	if not started or busy or dead or won or Talk.open:
		return
	var here = stage.rooms[room]
	var hero = stage.hero
	if hero.hit_stop > 0.0:
		hero.step(dt)
		return
	hero.step(dt)
	here.step(dt, hero)
	if dead:
		return
	if room == 0 and not talked and hero.position.distance_to(here.rim.position) < 22.0:
		arrive()
	elif room < 4 and here.opened and hero.position.x >= (room + 1) * SCREEN.x + 23.0:
		slide()
	elif room == 4:
		stage.boss.step(dt, hero)
		if dead or won:
			return
		if here.at(hero.position) in here.pits:
			if hero.left <= 0.0:
				if hero.grace <= 0.0:
					take_hit(15, hero.position)
				if not here.walkable(last_floor):
					last_floor = here.solid_near(last_floor)
				hero.position = last_floor
				hero.reset_physics_interpolation()
		elif hero.left <= 0.0 and here.walkable(hero.position):
			last_floor = hero.position
	show_hud()

func arrive():
	busy = true
	stage.hero.stop()
	stage.hero.pose("idle")
	var run = serial
	await Talk.say("cellar_in")
	if run != serial or not is_inside_tree():
		return
	talked = true
	stage.rooms[0].open()
	busy = false
	show_hud()

func slide():
	busy = true
	room += 1
	stage.hero.stop()
	stage.hero.pose("idle")
	var run = serial
	if settings and settings.reduce_motion:
		stage.camera.position.x = 128 + 256 * room
		stage.camera.reset_physics_interpolation()
	else:
		stage.scroll.play("to_" + str(room))
		await stage.scroll.animation_finished
	if run != serial:
		return
	stage.rooms[room].latch()
	last_floor = stage.hero.position
	if room == 4 and not boss_seen:
		await Talk.say("bailiff")
		if run != serial:
			return
		boss_seen = true
	busy = false
	show_hud()

func take_hit(amount, from):
	if busy or dead or won or stage.hero.grace > 0.0:
		return
	hp = maxi(0, hp - amount)
	stage.hero.recoil(from)
	Snd.play("hurt", 1.2)
	hurt.emit(amount)
	if hp == 0:
		dead = true
		stage.hero.hide()
		died.emit()
	show_hud()

func beat():
	if won:
		return
	won = true
	stage.hero.stop()
	stage.hero.pose("idle")
	hp = maxi(1, hp)
	show_hud()
	Snd.play("win")
	var run = serial
	await Talk.say("bailiff_down")
	if run == serial:
		done.emit()

func show_hud():
	stage.hud.text = "%03d hp" % hp
	if stage.hero.left > 0.0 and stage.hero.banks:
		stage.hud.text += "   " + "*".repeat(stage.hero.banks)
	stage.boss_hud.text = ("bailiff  " + str(stage.boss.hp) + "/" + str(stage.boss.MAX_HP)) if room == 4 else ""
	if dead:
		stage.note.text = "r  retry room"
	elif won:
		stage.note.text = "released"
	elif room == 0:
		stage.note.text = "through the grate" if talked else "walk over to rimmy"
	elif room == 1:
		stage.note.text = "through the grate" if stage.rooms[1].opened else "wasd  walk     j / space  headbutt"
	elif room == 2:
		var bell_room = stage.rooms[2]
		if bell_room.rung:
			stage.note.text = "through the grate"
		elif bell_room.bell_hint > 0.0:
			stage.note.text = "the bell needs a ricochet"
		else:
			stage.note.text = "bank off the low wall into the bell"
	elif room == 3:
		stage.note.text = "through the grate" if stage.rooms[3].opened else "bank a hit through the armour"
	else:
		stage.note.text = stage.boss.hint()
