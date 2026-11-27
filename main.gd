extends Node3D

const ROOMS = ["shaft", "landing", "hall", "below", "tower", "bear_house", "clicks", "arena", "counting", "way_out"]

# anything that shows up mid fight, loaded while its still black
# story beats that are only a noise and a bit of a shake
const BEATS = {
	"seam_shut": ["gate", 0.8, 0.3], "seam_open": ["gate", 1.1, 0.3], "ledger_open": ["window", 0.9, 0.0],
	"hold_on_frame": ["blink", 0.8, 0.0], "auditor_shift": ["scrape", 0.9, 0.2], "lid_open": ["click", 0.8, 0.0],
	"bailiff_spill": ["bones", 1.0, 0.4], "slip_retract": ["scrape", 1.4, 0.0], "cellar_top": ["flat", 1.2, 0.0],
	"clicks": ["click", 1.0, 0.0], "shift_wall": ["rumble", 0.9, 0.5], "wall_voice": ["drip", 0.7, 0.0],
	"wall_tap": ["hard", 1.4, 0.15], "eyes_follow": ["blink", 1.1, 0.0],
}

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
var chatter = {}
var quiet = 20.0
var still = 0.0
var last_at = Vector3.ZERO

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for n in get_children():
		n.process_mode = PROCESS_MODE_PAUSABLE
	cam.ball = ball
	hud.start(self)
	rimmy.hide()
	ball.died.connect($return_by_death.go)
	Talk.cue.connect(beat)
	ball.frozen = true
	chatter = lines("mutters")
	chatter["idle"] = lines("idle").get("", [])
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

func beat(n):
	if BEATS.has(n):
		var b = BEATS[n]
		Snd.play(b[0], b[1])
		if b[2] > 0.0:
			Fx.bump(b[2])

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
		chat(dt)

# rimmy talks to himself when nothing else is going on
func lines(file):
	var out = {}
	var part = ""
	for l in FileAccess.get_file_as_string("res://story/%s.txt" % file).split("\n"):
		if l.begins_with("# "):
			part = l.substr(2).strip_edges()
		elif ": " in l and not l.begins_with("//"):
			out[part] = out.get(part, []) + [l.split(": ", true, 1)[1]]
	return out

func chat(dt):
	if Talk.open or ball.frozen or is_instance_valid(hud.foe) or not rimmy.visible or not rimmy.follow:
		return
	var p = ball.global_position
	if p.distance_to(last_at) > 0.4:
		last_at = p
		still = 0.0
	still += dt
	quiet -= dt
	var part = "auditor" if room.name == "counting" else str(room.name)
	if still > 14.0:
		still = -40.0
		say_one("idle")
	elif quiet <= 0.0:
		quiet = randf_range(50.0, 75.0)
		say_one(part)

func say_one(part):
	var left = chatter.get(part, [])
	if left.is_empty():
		return
	rimmy.mutter(left.pop_at(randi() % left.size()))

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
