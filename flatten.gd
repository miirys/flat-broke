extends CanvasLayer

# flat or deep, everyone asks this

signal flipped(flat)

var flat = false
var lane = 0.0
var k = 0.0
var t: Tween
@onready var pane = $pane

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	show_k(0.0)

func set_flat(on, at_lane = 0.0, secs = 0.6):
	lane = at_lane
	if on == flat:
		return
	flat = on
	if t:
		t.kill()
	t = create_tween().set_ignore_time_scale()
	t.tween_method(show_k, k, 1.0 if on else 0.0, secs).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if secs > 0.0:
		Snd.play("flat" if on else "deep", 1.0, -2.0)
	flipped.emit(on)

func show_k(v):
	k = v
	pane.visible = k > 0.01
	pane.material.set_shader_parameter("open", k)
	RenderingServer.global_shader_parameter_set("flatness", k)

func spot(uv):
	pane.material.set_shader_parameter("from", uv)
