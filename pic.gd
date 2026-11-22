extends MeshInstance3D
class_name Pic

# pixel person standing in the 3d world, feet at 0

static var sizes = {}

@export var sheet = "slime"
@export var first = "idle"

var info
var row = ""
var clock = 0.0
var fps = 10.0
var once = false
var frame = 0
var flip = 1.0
var flash = 0.0
@export var middle = false

signal ended

func _ready():
	if sizes.is_empty():
		sizes = JSON.parse_string(FileAccess.get_file_as_string("res://sprites/sizes.json"))
	use(sheet)
	play(first)

func use(n):
	sheet = n
	info = sizes[n]
	var q = QuadMesh.new()
	q.size = Vector2(info.w, info.h) / 24.0
	if not middle:
		q.center_offset = Vector3(0, info.h / 48.0 - 2.0 / 24.0, 0)
	mesh = q
	var m = ShaderMaterial.new()
	m.shader = load("res://art/person.gdshader")
	m.set_shader_parameter("tex", load("res://sprites/%s.png" % n))
	material_override = m
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 2.0

func play(n, rate = 10.0, one = false):
	if n == row and not one:
		fps = rate
		return
	row = n
	fps = rate
	once = one
	clock = 0.0
	show_frame(0)

func show_frame(f):
	frame = f
	var r = info.rows[row]
	var tex = material_override.get_shader_parameter("tex").get_size()
	set_instance_shader_parameter("cell", Vector4(f * info.w / tex.x, r[0] * info.h / tex.y, info.w / tex.x, info.h / tex.y))

func _process(dt):
	clock += dt * fps
	var n = int(info.rows[row][1])
	var f = int(clock)
	if once:
		if f >= n and frame == n - 1 and clock < 900.0:
			clock = 999.0
			ended.emit()
		f = min(f, n - 1)
	else:
		f = f % n
	if f != frame:
		show_frame(f)
	flash = max(0.0, flash - dt * 5.0)
	set_instance_shader_parameter("flash", flash)
	set_instance_shader_parameter("flip", flip)
