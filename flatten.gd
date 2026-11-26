extends CanvasLayer

# is the room flat or deep, everyone asks this

signal flipped(flat)

var flat = false
var lane = 0.0
var k = 0.0
var t

@onready var pane = $pane

func _ready():
	show_k(0.0)

func px():
	return max(1.0, round(get_window().size.y / 260.0))

func set_flat(on, at_lane = 0.0, secs = 0.8):
	lane = at_lane
	if on == flat and secs > 0.0:
		return
	flat = on
	if t:
		t.kill()
	var to = 1.0 if on else 0.0
	if secs <= 0.0 or Set.reduce_motion:
		show_k(to)
		tear(0.0)
		flipped.emit(on)
		return
	Snd.play("flat" if on else "deep", 1.0, -2.0)
	flipped.emit(on)
	t = create_tween().set_ignore_time_scale()
	t.tween_method(show_k, k, to, secs).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN_OUT)
	t.parallel().tween_method(tear, 0.0, 1.0, secs * 0.45)
	t.tween_method(tear, 1.0, 0.0, 0.25)

func show_k(v):
	k = v
	pane.visible = k > 0.01
	pane.material.set_shader_parameter("open", k)
	pane.material.set_shader_parameter("px", px())

func tear(v):
	pane.material.set_shader_parameter("tear", v)

func spot(uv):
	pane.material.set_shader_parameter("from", uv)
