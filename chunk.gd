@tool
extends StaticBody3D

# a box of stone. textures come from where it is in the world so they line up

const SKINS = {
	"wall": ["wall", "trim"],
	"low": ["wall_low", "trim"],
	"big": ["big", "floor"],
	"ground": ["big", "floor"],
	"trim": ["trim", "trim"],
	"pillar": ["pillar", "trim"],
	"cobble": ["cobble", "cobble"],
	"wood": ["plank", "plank"],
	"iron": ["iron", "iron"],
	"door": ["door", "plank"],
}

@export var size = Vector3(4, 4, 1):
	set(v):
		size = v
		build()
@export var skin = "wall":
	set(v):
		skin = v
		build()
@export var solid = true
@export var dark = 1.0

static var mats = {}

func _ready():
	build()

func build():
	if not is_inside_tree():
		return
	var m = get_node_or_null("mesh")
	if not m:
		m = MeshInstance3D.new()
		m.name = "mesh"
		add_child(m)
		var c = CollisionShape3D.new()
		c.name = "shape"
		add_child(c)
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	m.material_override = rock(skin, dark)
	$shape.shape = BoxShape3D.new()
	$shape.shape.size = size
	$shape.disabled = not solid
	collision_mask = 0

static func rock(n, d):
	var key = n + str(d)
	if not mats.has(key):
		var m = ShaderMaterial.new()
		m.shader = load("res://art/rock.gdshader")
		m.set_shader_parameter("side", load("res://tex/%s.png" % SKINS[n][0]))
		m.set_shader_parameter("side_n", load("res://tex/%s_n.png" % SKINS[n][0]))
		m.set_shader_parameter("top", load("res://tex/%s.png" % SKINS[n][1]))
		m.set_shader_parameter("top_n", load("res://tex/%s_n.png" % SKINS[n][1]))
		m.set_shader_parameter("dark", d)
		mats[key] = m
	return mats[key]
