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
@export var dim_light = 1.0
@export var face = 0.0
@export var hold_player = false

signal done

var game
var ball
var cam
var over = false
var safe = Vector3.ZERO

func _ready():
	add_to_group("room")
	merge()

# one multimesh per kit piece or the browser cries about draw calls
func merge():
	var piles = {}
	for p in $kit.get_children():
		for m in p.find_children("*", "MeshInstance3D", true, false):
			# no door leaves, only frames
			if m.name.ends_with("_door"):
				continue
			var key = [m.mesh, floor(m.global_position.x / 16.0), floor(m.global_position.y / 24.0)]
			if not piles.has(key):
				piles[key] = []
			piles[key].append(m.global_transform)
		p.queue_free()
	for key in piles:
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = key[0]
		mm.instance_count = piles[key].size()
		for i in piles[key].size():
			mm.set_instance_transform(i, piles[key][i])
		var n = MultiMeshInstance3D.new()
		n.multimesh = mm
		add_child(n)

func enter():
	safe = $spawn.global_position
	ball.put(safe)
	start()

func start():
	pass

func again():
	pass

func finish():
	if not over:
		over = true
		done.emit()
