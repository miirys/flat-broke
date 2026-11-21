extends Node3D

const ROOMS = ["shaft", "landing", "hall", "tower", "bear_house", "clicks", "arena", "way_out"]

@onready var ball = $boing
@onready var cam = $cam
@onready var hud = $hud
@onready var marl = $marl
@onready var env = $env.environment
@onready var sun = $sun

var room
var at = 0
var mana = 31
var playing = false
var pike = null
var mine = false
var away = 0.0
var clock = 0.0
var hold = []

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for n in get_children():
		n.process_mode = PROCESS_MODE_PAUSABLE
	cam.ball = ball
	hud.start(self)
	marl.hide()
	ball.died.connect($return_by_death.go)
	ball.frozen = true
	if OS.has_feature("web"):
		mine = true
	load_room(0)
	warm()
	$title.show()
	Snd.music("calm", 3.0)
	await get_tree().create_timer(0.8).timeout
	hud.fade(0.0, 1.4)

# draw everything once behind the black so it doesnt hitch later
func warm():
	for n in ROOMS:
		hold.append(load("res://rooms/%s.tscn" % n))
	var bits = []
	for n in ["lil_guy", "maple", "wizard", "pike", "zap"]:
		var o = load("res://%s.tscn" % n).instantiate()
		hold.append(load("res://%s.tscn" % n))
		add_child(o)
		o.process_mode = PROCESS_MODE_DISABLED
		o.remove_from_group("foes")
		o.global_position = cam.global_position + Vector3(bits.size() - 2, -6, 0)
		bits.append(o)
	Dim.show_k(0.02)
	await get_tree().create_timer(0.5).timeout
	for o in bits:
		o.queue_free()
	if not Dim.flat:
		Dim.show_k(0.0)

func load_room(n):
	at = n
	if room:
		room.queue_free()
		room.remove_from_group("room")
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
	ball.hp = 100
	ball.target = null
	Dim.set_flat(room.flat, room.lane, 0.0)
	if not room.flat:
		Dim.show_k(0.0)
	else:
		Dim.show_k(1.0)
	env.ambient_light_energy = room.dim_light * gloom()
	hud.goal(room.goal)
	hud.boss(null)
	room.enter()
	cam.snap()
	if marl.follow:
		marl.global_position = ball.global_position
	if playing:
		Snd.music(room.tune)

func gloom():
	return lerp(0.5, 0.8, clamp(mana / 31.0, 0.0, 1.0))

func next():
	ball.frozen = true
	Snd.play("gate", 1.2, -8.0)
	await hud.fade(1.0, 0.45).finished
	load_room(at + 1)
	await get_tree().create_timer(0.15).timeout
	hud.fade(0.0, 0.5)
	if not Talk.open and not room.hold_player:
		ball.frozen = false

func _input(e):
	if $end.visible and e is InputEventKey and e.pressed and e.physical_keycode == KEY_R:
		get_viewport().set_input_as_handled()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Snd.cut()
		get_tree().reload_current_scene()
		return
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		if get_tree().paused and e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_WHEEL_UP:
				cam.sens = min(cam.sens * 1.1, 0.01)
			if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				cam.sens = max(cam.sens / 1.1, 0.0005)
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_viewport().set_input_as_handled()
	if not playing and $title.visible:
		begin()

func begin():
	playing = true
	Snd.play("pick")
	var t = create_tween()
	t.tween_property($title/all, "modulate:a", 0.0, 0.5)
	t.tween_callback($title.hide)
	room.begin()

func _process(dt):
	if playing:
		clock += dt
	var lost = mine and playing and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	away = away + dt if lost else 0.0
	var stop = away > 0.25
	if get_tree().paused != stop:
		get_tree().paused = stop
		$pause.visible = stop
	sun.light_energy = lerp(0.35, 0.42, Dim.k)
	env.ambient_light_color = Color("7a7fa6").lerp(Color("b9a9b8"), Dim.k)

func _physics_process(_dt):
	if not get_tree().paused and playing and not ball.frozen and room and ball.global_position.y < room.dead_below:
		ball.ghost = 0.0
		ball.hurt(25, ball.global_position + Vector3.RIGHT)
		if ball.hp > 0:
			room.go_back()

func the_end():
	playing = false
	$end/all/time.text = "%d:%02d     bounced back %d times     dungeon mp %d%%" % [int(clock) / 60, int(clock) % 60, $return_by_death.deaths, mana]
	$end.show()
