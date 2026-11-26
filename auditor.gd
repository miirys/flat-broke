extends Boss

const WALL = preload("res://fx/boss_barrier.tscn")
const PLANS = [
	["stamp", "paper", "coins", "view", "rope", "ledger"],
	["ledger", "rope", "stamp", "view", "paper", "coins"],
	["ledger", "view", "paper", "stamp", "rope", "coins"]
]
const DUE = ["attack", "jump", "floor", "depth"]

@export var floor_path: NodePath
@onready var tile = get_node_or_null(floor_path) if not floor_path.is_empty() else null

var flat = false
var gap = 0.0
var side = 1.0
var beat = 0
var due = 0
var seized = ""
var seizure = 0.0
var saved_flat = false

func again():
	restore()
	super()
	flat = false
	due = 0
	Dim.set_flat(false, home.z, 0.0)
	$book.hide()
	rest_hands()

func thresholds():
	return [0.66, 0.33]

func _physics_process(dt):
	if seizure > 0.0 and not waiting and not ball.frozen:
		seizure -= dt
		if seizure <= 0.0:
			restore()
	super(dt)

func pick():
	beat = 0
	side = signf(ball.global_position.x + 0.01)
	var list = PLANS[phase]
	var next = list[turn % list.size()]
	turn += 1
	if next == "ledger" and DUE[due % DUE.size()] == "depth" and flat and seized != "depth":
		next = "view"
		turn -= 1
	$book.hide()
	match next:
		"stamp":
			cue(next, "up", "click", 0.93, 1.35, 2.25)
		"paper":
			cue(next, "clap", "scrape", 1.21, 2.55, 2.45)
			$hands.play("paper")
			gap = -2.7 if ball.global_position.z > 0 else 2.7
		"coins":
			cue(next, "point", "crystal", 0.95, 1.32, 2.25)
		"ledger":
			cue(next, "call", "gate", 1.4, 0.55, 2.7)
			$book.show()
			var thing = DUE[due % DUE.size()]
			notice.emit("collecting / " + thing)
		"view":
			cue(next, "call", "click", 1.45, 0.75, 2.35)
		"rope":
			cue(next, "point", "scrape", 0.95, 1.38, 2.25)

func tell(_dt):
	if move == "ledger" and DUE[due % DUE.size()] == "depth":
		if (beat == 0 and t > 0.52) or (beat == 1 and t > 0.96):
			beat += 1
			Snd.play("click", 1.0 + beat * 0.16)
	if move == "view" and beat == 0 and t > 0.8:
		beat = 1
		Snd.play("click", 1.25)
		notice.emit("side view" if not flat else "depth")
	if marked or t < wind * 0.27:
		return
	marked = true
	match move:
		"coins":
			lane_mark(Vector3(-8, 0, aim.z), Vector3(8, 0, aim.z), 0.8 if flat else 1.55)
		"paper":
			if flat:
				lane_mark(Vector3(side * 9.5, 0, 0), Vector3(side * 8.5, 0, 0), 0.32)
				notice.emit("jump the bottom sheet")
			else:
				lane_mark(Vector3(side * 8.8, 0, -5.0), Vector3(side * 8.8, 0, gap - 1.45), 0.28)
				lane_mark(Vector3(side * 8.8, 0, gap + 1.45), Vector3(side * 8.8, 0, 5.0), 0.28)
				lane_mark(Vector3(-8.8, 0, gap), Vector3(8.8, 0, gap), 0.13).safe()
		"rope":
			aim.x = clampf(aim.x * 0.5, -4.0, 4.0)
			lane_mark(Vector3(aim.x, 0, -5), Vector3(aim.x, 0, 5), 0.4)
		"ledger":
			if DUE[due % DUE.size()] == "floor":
				lane_mark(Vector3(0, 0, -4), Vector3(0, 0, 4), 1.95)

func cast():
	beat = 0
	match move:
		"stamp":
			stamp(0)
		"paper":
			pose("clap")
			paper()
		"coins":
			pose("point")
		"ledger":
			repossess()
		"view":
			if seized != "depth":
				set_view(not flat)
		"rope":
			barrier(Vector3(aim.x, 0.5, 0), Vector3(0.36, 0.56, 10), Vector3.ZERO, 2.1, 12, false)

func act(_dt):
	if move == "stamp" and beat == 0 and t > 0.58:
		beat = 1
		stamp(1)
	if move == "coins" and beat < 3 and t > 0.11 + beat * 0.18:
		var at = Vector3(-side * 6.5, 0.52, aim.z + (beat - 1) * (0.0 if flat else 0.9))
		shot("coin", at, Vector3(side * (7.0 + beat * 1.25), 0.9 + beat * 0.3, 0), 13)
		Snd.play("pick", 0.9 + beat * 0.15)
		beat += 1

func stamp(hand):
	pose("stamp", 1.15)
	var at = ($stamp_hand if hand == 0 else $free_hand).global_position
	if flat:
		at.z = Dim.lane
	shot("stamp", at, at.direction_to(ball.global_position) * 9.4, 17, 29)
	Snd.play("hard", 1.3, -5.0)

func paper():
	var x = side * 9.4
	var v = Vector3(-side * 7.6, 0, 0)
	if flat:
		barrier(Vector3(x, 0.38, 0), Vector3(0.55, 0.76, 2.2), v, 2.55, 19, true)
		barrier(Vector3(x, 3.52, 0), Vector3(0.55, 1.8, 2.2), v, 2.55, 19, true)
	else:
		paper_half(x, -5.3, gap - 1.45, v)
		paper_half(x, gap + 1.45, 5.3, v)

func paper_half(x, a, b, v):
	barrier(Vector3(x, 1.68, (a + b) * 0.5), Vector3(0.55, 3.35, b - a), v, 2.55, 19, true)

func barrier(at, size_box, speed, secs, n, paper_sheet):
	spawn(WALL, at).start(ball, size_box, speed, secs, n, paper_sheet)

func set_view(on):
	flat = on
	Dim.set_flat(on, home.z, 0.72)
	view.emit(on)

func repossess():
	restore()
	seized = DUE[due % DUE.size()]
	due += 1
	seizure = 8.0
	Snd.play("grab", 0.9)
	match seized:
		"attack":
			ball.taken = seized
			ball.lunge = 0.0
			ball.spinning = 0.0
			ball.diving = false
		"jump":
			ball.taken = seized
		"floor":
			tile_on(false)
		"depth":
			saved_flat = flat
			set_view(true)

func restore():
	match seized:
		"attack", "jump":
			if is_instance_valid(ball):
				ball.taken = ""
		"floor":
			tile_on(true)
		"depth":
			set_view(saved_flat)
	if seized != "":
		Snd.play("pick")
		notice.emit(seized + " returned")
	seized = ""
	seizure = 0.0

func tile_on(on):
	if is_instance_valid(tile):
		tile.visible = on
		tile.collision_layer = 1 if on else 0

func change_phase():
	rest_hands()
	$book.hide()
	pose("call")
	Snd.play("bell", 0.8)
	notice.emit("next in line" if phase == 1 else "final notice")

func recover_pose():
	rest_hands()
	$book.hide()
	pose("hurt")

func weakness():
	return super() and hits < 2

func finish_pose():
	rest_hands()
	restore()
	$book.hide()
	pose("hurt")

func rest_hands():
	$hands.stop()
	$free_hand.offset = Vector2.ZERO
	$stamp_hand.offset = Vector2.ZERO

func _exit_tree():
	if is_instance_valid(ball) and ball.taken == seized:
		ball.taken = ""
