extends Node

var stop_till = 0
var shake = 0.0
var star_mat = ShaderMaterial.new()
var font = load("res://fonts/pixel.ttf")
var dot = BoxMesh.new()

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	star_mat.shader = load("res://art/bam.gdshader")
	dot.size = Vector3.ONE * 0.11

func _process(dt):
	shake = max(0.0, shake - dt * 2.5)
	Engine.time_scale = 0.04 if Time.get_ticks_msec() < stop_till else 1.0

func time_out(ms):
	stop_till = max(stop_till, Time.get_ticks_msec() + ms)

func bump(a):
	shake = max(shake, a)

func room():
	return get_tree().get_first_node_in_group("room")

func star(at, size = 2.0):
	if not room():
		return
	var m = MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	m.material_override = star_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room().add_child(m)
	m.global_position = at
	m.scale = Vector3.ONE * size
	m.set_instance_shader_parameter("turn", randf() * TAU)
	var t = m.create_tween()
	t.tween_method(func(v): m.set_instance_shader_parameter("age", v), 0.0, 1.0, 0.22)
	t.tween_callback(m.queue_free)

func bits(at, color, n = 10, fast = 6.0):
	if not room():
		return
	var p = CPUParticles3D.new()
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.mesh = dot
	p.material_override = m
	p.amount = n
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.6
	p.direction = Vector3.UP
	p.spread = 120.0
	p.initial_velocity_min = fast * 0.4
	p.initial_velocity_max = fast
	p.gravity = Vector3(0, -16, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	room().add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)

func number(at, text, color = Color.WHITE, size = 1.0):
	if not room():
		return
	var l = Label3D.new()
	l.text = str(text)
	l.font = font
	l.font_size = 32
	l.outline_size = 12
	l.modulate = color
	l.outline_modulate = Color("1b1020")
	l.pixel_size = 0.014 * size
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	room().add_child(l)
	l.global_position = at + Vector3(randf_range(-0.3, 0.3), 0.4, 0)
	var t = l.create_tween()
	t.tween_property(l, "position:y", l.position.y + 1.1, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_property(l, "modulate:a", 0.0, 0.2)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.2)
	t.tween_callback(l.queue_free)
