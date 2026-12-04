extends Boss

signal fold

const PRINT = preload("res://fx/boss_print.tscn")

@export var floor_path: NodePath
@onready var tile = get_node(floor_path)
@onready var crack = tile.get_node("crack")
@onready var seal = $hands/stamp_hand/seal

var mode = 0
var beat = 0
var next_view = 0
var seizure = 0.0
var take_floor = false
var inked = false
var prints = []

func again():
	super()
	mode = 0
	take_floor = false
	inked = false
	$book.animation = "ledger"
	for o in prints:
		if is_instance_valid(o):
			o.queue_free()
	prints.clear()
	put_floor_back()
	$book.hide()
	rest_stamp()

func thresholds():
	return [0.5, 0.29]

func _physics_process(dt):
	if not waiting and seizure > 0.0 and not ball.frozen:
		seizure -= dt
		if seizure <= 0.0:
			var p = ball.global_position
			if absf(p.x - tile.position.x) < 2.3 and p.y < 0.5 and p.y > -1.7:
				seizure = 0.1
			else:
				put_floor_back()
	super(dt)

func pick():
	turn += 1
	if take_floor:
		cue("ledger", "call", "scrape", 1.3, 0.25, 0.35)
		$book.show()
		crack.show()
		crack.get_node("anim").play("split")
	else:
		cue("stamp", "up", "scrape", 0.92, 1.0, 0.45)
		var left = aim.x > home.x
		$hands.scale.x = -1.0 if left else 1.0
		$hands/free_hand.flip_h = left
		$hands/stamp_hand.flip_h = left
		$throw.play("throw")
	take_floor = not take_floor

func warn_view(to):
	next_view = to
	beat = 0
	cue("view", "call", "", 0.56, 0.0, 0.18)
	Snd.play("click")

func tell(_dt):
	if move == "view" and beat == 0 and t >= 0.28:
		beat = 1
		Snd.play("click", 1.15)
	if move == "view" and beat == 1 and t >= wind - 0.16:
		beat = 2
		fold.emit()

func cast():
	match move:
		"ledger":
			seizure = 2.7
			crack.hide()
			tile.hide()
			tile.collision_layer = 0
			Snd.play("grab", 0.9)
			Fx.bump(0.35)
			get_tree().call_group("rimmy", "squash", tile.global_position)
		"view":
			mode = next_view
			view.emit(mode == 1)

func throw_stamp():
	var at = seal.global_position
	var to = ball.global_position
	if Dim.flat:
		at.z = Dim.lane
		to.z = Dim.lane
	to.y = clampf(to.y, 0.85, 3.0)
	pose("stamp")
	shot("stamp", at, at.direction_to(to) * 6.2, 12, 45)
	Snd.play("hard", 1.3, -5.0)

func print_at(p):
	var o = spawn(PRINT, p + Vector3.UP * 0.02)
	o.get_node("pic").frame = 0 if Dim.flat else 1
	if Dim.flat:
		# stick it on the front of the tiles or you cant see it
		o.global_position = Vector3(p.x, tile.global_position.y + 0.15, tile.global_position.z + tile.size.z / 2 + 0.02)
		o.get_node("pic").rotation.x = 0.0
	prints.append(o)
	if prints.size() > 3:
		var old = prints.pop_front()
		if is_instance_valid(old):
			old.queue_free()

func returned(who, n):
	if not inked and hp > 0 and not waiting:
		inked = true
		$book.animation = "inked"
	super(who, n)

func put_floor_back():
	seizure = 0.0
	tile.show()
	tile.collision_layer = 1
	crack.hide()

func took_hit():
	if phase == 2:
		var views = [0, 1, 2]
		views.erase(mode)
		warn_view(views.pick_random())

func change_phase():
	take_floor = false
	warn_view(phase)

func weakness():
	return false

func recover_pose():
	rest_stamp()
	$book.hide()
	crack.hide()
	pose("hurt")

func finish_pose():
	put_floor_back()
	rest_stamp()
	$book.hide()
	pose("hurt")

func rest_stamp():
	$throw.stop()
	$hands/stamp_hand.position = Vector3(1.7, 1.64, 0)
	$hands/stamp_hand.animation = "stamp"
	seal.hide()
