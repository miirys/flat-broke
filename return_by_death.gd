extends Node

var deaths = 0
var t
var bus = -1
var db = 0.0
var pane
var layer

@onready var game = get_parent()

func _ready():
	bus = AudioServer.get_bus_index("Music")
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	pane = ColorRect.new()
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grab = BackBufferCopy.new()
	grab.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	layer.add_child(grab)
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float grey = 0.0;

void fragment() {
	vec3 rgb = texture(screen, SCREEN_UV).rgb;
	float y = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
	COLOR = vec4(mix(rgb, vec3(y), grey), 1.0);
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	pane.material = mat
	layer.add_child(pane)
	await get_tree().process_frame
	await get_tree().process_frame
	layer.hide()

func go():
	deaths += 1
	game.mana = max(1, game.mana - 3)
	var ball = game.ball
	var pic = ball.pic
	var at = ball.global_position
	var ray = PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 8.0, 5)
	var hit = ball.get_world_3d().direct_space_state.intersect_ray(ray)
	var floor_pos = hit.position + Vector3.UP * ball.R if hit else ball.floor_at
	if not hit:
		ball.put(floor_pos)
		game.cam.snap()
	ball.vel = Vector3.ZERO
	ball.get_node("trail").hide()
	pic.show()
	pic.animation = "squash"
	pic.rotation.z = 0.0
	db = AudioServer.get_bus_volume_db(bus)
	duck(db - 20.0)
	Fx.stop_till = 0
	Fx.bump(0.4)
	Snd.play("pulled_deep" if game.hud.foe else "pulled_back", 1.0, 3.0)
	game.cam.process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	layer.show()
	pane.material.set_shader_parameter("grey", 1.0)
	t = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale()
	t.tween_property(ball, "global_position", floor_pos, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(pic, "scale", Vector3(1.22, 0.11, 1.0), 0.17)
	t.parallel().tween_property(pic, "position:y", -0.42, 0.17)
	t.tween_interval(0.50)
	t.tween_callback(back)
	t.tween_property(pic, "scale", Vector3.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(pic, "position:y", 0.0, 0.26)
	t.parallel().tween_method(grey, 1.0, 0.0, 0.34)
	t.parallel().tween_method(duck, db - 20.0, db, 0.34)
	await t.finished
	cancel()
	ball.frozen = false

func back():
	var room = game.room
	var ball = game.ball
	game.cam.shot = null
	game.env.ambient_light_energy = room.light * game.gloom()
	room.again()
	ball.hp = 100
	room.go_back()
	ball.squash = 0.0
	ball.squash_v = 0.0
	ball.flip = 0.0
	ball.ghost = 1.5
	game.cam.snap()
	game.rimmy.global_position = room.safe
	Snd.play("pulled_quick", 1.0, -2.0)

func grey(k):
	pane.material.set_shader_parameter("grey", k)

func cancel():
	if not t:
		return
	t.kill()
	t = null
	layer.hide()
	game.ball.get_node("trail").show()
	game.cam.process_mode = PROCESS_MODE_PAUSABLE
	duck(db)
	get_tree().paused = false

func duck(to):
	AudioServer.set_bus_volume_db(bus, to)

func _exit_tree():
	if t:
		duck(db)
