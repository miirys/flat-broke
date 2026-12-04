extends Node3D
class_name Room

@export var flat = false
@export var lane = 0.0
@export var tune = "halls"
@export var goal = ""
@export var left_end = -1000.0
@export var right_end = 1000.0
@export var low = 0.0
@export var dead_below = -8.0
@export var light = 1.0
@export var face = 0.0
@export var hold_player = false
# empty = anywhere
@export var cam_box = AABB()
@export var cam_turn = PI
@export var cam_rail = false

signal done

var game
var ball
var cam
var over = false
var warming = false
var safe = Vector3.ZERO
var safe_flat = false
var falls = 0
var fill

func _ready():
	add_to_group("room")
	if left_end > -999.0:
		fill = preload("res://chunk.tscn").instantiate()
		fill.solid = false
		fill.dark = 0.4
		fill.visible = false
		fill.position = Vector3((left_end + right_end) / 2, low + 30.0, lane - 40.0)
		fill.skin = "big"
		fill.size = Vector3(right_end - left_end + 60.0, 80.0, 1.0)
		add_child(fill)
	set_process(has_node("front") or fill != null)

func enter():
	ball.wide_view = false
	safe = $spawn.global_position
	safe_flat = flat
	ball.put(safe)
	start()

func start():
	pass

func go_back():
	falls += 1
	Dim.set_flat(safe_flat, lane, 0.0)
	ball.put(safe)

func again():
	pass

func wait(s):
	await get_tree().create_timer(s, false).timeout

func finish():
	if not over:
		over = true
		done.emit()

func _process(_dt):
	if fill:
		fill.visible = Dim.k > 0.02
	if has_node("front"):
		$front.visible = Dim.k < 0.35 and not cam_rail
