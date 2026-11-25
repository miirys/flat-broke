extends Node3D

const ROOMS = ["shaft", "landing", "hall", "below", "tower", "bear_house", "clicks", "arena", "counting", "way_out"]

# anything that shows up mid fight, loaded while its still black
const SOON = [
	preload("res://leftover.tscn"), preload("res://maple.tscn"), preload("res://wizard.tscn"),
	preload("res://wick.tscn"), preload("res://ceiling.tscn"), preload("res://zap.tscn"),
	preload("res://fx/slash.tscn"), preload("res://fx/star.tscn"), preload("res://fx/ring.tscn"),
	preload("res://fx/bits.tscn"), preload("res://fx/number.tscn"),
]

@onready var ball = $boing
@onready var cam = $cam
@onready var hud = $hud
@onready var rimmy = $rimmy
@onready var env = $env.environment

var room
var at = 0
var mana = 31
var playing = false
var pike = null
var clock = 0.0

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for n in get_children():
		n.process_mode = PROCESS_MODE_PAUSABLE
	cam.ball = ball
	hud.start(self)
	rimmy.hide()
	ball.died.connect($return_by_death.go)
	ball.frozen = true
	load_room(0)
	await warm()
	Snd.music("calm", 3.0)
	hud.fade(0.0, 1.4)

# draw everything once so nothing hitches the first time you hit something
func warm():
	var old = []
	for s in SOON:
		var o = s.instantiate()
		o.process_mode = PROCESS_MODE_DISABLED
		if o.is_in_group("foes"):
			o.remove_from_group("foes")
		room.add_child(o)
		o.global_position = cam.global_position - cam.global_basis.z * 8.0 + cam.global_basis.x * (old.size() - 5)
		old.append(o)
	Dim.show_k(0.02)
	await get_tree().create_timer(0.5).timeout
	for o in old:
		if is_instance_valid(o):
			o.queue_free()
	if not Dim.flat:
		Dim.show_k(0.0)

func load_room(n):
	at = n
	if room:
		room.remove_from_group("room")
		room.queue_free()
	room = load("res://rooms/%s.tscn" % ROOMS[n]).instantiate()
	room.game = self
	room.ball = ball
	room.cam = cam
	add_child(room)
	move_child(room, 0)
	room.process_mode = PROCESS_MODE_PAUSABLE
	room.done.connect(next)
	cam.left_end = room.left_end
	cam.right_end = room.right_end
	cam.low = room.low
	cam.yaw = room.face
	cam.pitch = -0.3
	cam.shot = null
	cam.fall = 0.0
	ball.hp = 100
	ball.target = null
	Dim.set_flat(room.flat, room.lane, 0.0)
	env.ambient_light_energy = room.light * gloom()
	hud.goal(room.goal)
	hud.boss(null)
	room.enter()
	cam.snap()
	if rimmy.follow:
		rimmy.global_position = ball.global_position
	if playing:
		Snd.music(room.tune)

func gloom():
	return lerp(0.55, 0.85, clamp(mana / 31.0, 0.0, 1.0))

func next():
	ball.frozen = true
	Snd.play("gate", 1.2, -8.0)
	await hud.fade(1.0, 0.45).finished
	load_room(at + 1)
	await get_tree().create_timer(0.15).timeout
	hud.fade(0.0, 0.5)
	if not Talk.open and not room.hold_player:
		ball.frozen = false

func begin():
	playing = true
	hud.menu.hide_title()
	room.begin()

func _process(dt):
	if playing and not get_tree().paused:
		clock += dt

func _physics_process(_dt):
	if get_tree().paused or not playing or ball.frozen:
		return
	if ball.global_position.y < room.dead_below:
		ball.ghost = 0.0
		ball.hurt(25, ball.global_position + Vector3.RIGHT)
		if ball.hp > 0:
			room.go_back()

func the_end():
	playing = false
	$end.start(clock, $return_by_death.deaths, mana)
