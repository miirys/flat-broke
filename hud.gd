extends CanvasLayer

# two huds, old one for flat rooms and a clean one for the rest

var game
var ball
var cam
var shown = 100.0
var hint_t = 0.0
var force = null

@onready var old = $old
@onready var new = $new
@onready var tag = $tag
@onready var tip = $tip

func _ready():
	tag.hide()
	tip.hide()
	$fade.show()

func start(g):
	game = g
	ball = g.ball
	cam = g.cam

func goal(s):
	old.get_node("quest/what").text = s
	new.get_node("goal").text = s

func hint(s, secs = 5.0):
	tip.text = s
	hint_t = secs

func fade(to, secs):
	var t = create_tween().set_ignore_time_scale()
	t.tween_property($fade, "color:a", to, secs)
	return t

func boss(p):
	$boss.visible = p != null
	if p:
		$boss/name.text = p.title
		$boss/bar.max_value = p.full
		$boss/bar.value = p.hp

func _process(dt):
	if not ball:
		return
	var on = game.playing and not Talk.open
	old.visible = on and Dim.k > 0.5
	new.visible = on and Dim.k <= 0.5
	shown = lerp(shown, float(ball.hp), 1.0 - exp(-9.0 * dt))
	for b in [old.get_node("me/hp"), new.get_node("hp")]:
		b.value = shown
	old.get_node("me/num").text = "%d/100" % ball.hp
	old.get_node("mana/num").text = "%d%%" % game.mana
	new.get_node("mana").text = "mana %d%%" % game.mana
	var c = old.get_node("combo")
	c.visible = ball.combo > 1
	c.text = "%d combo" % ball.combo
	new.get_node("combo").visible = ball.combo > 1
	new.get_node("combo").text = str(ball.combo)
	hint_t -= dt
	tip.visible = hint_t > 0.0 and on
	var f = ball.target
	tag.visible = on and is_instance_valid(f) and ball.charged and not ball.frozen
	if tag.visible:
		point_at(f.middle() + Vector3.RIGHT * (f.girth + 0.3))
		tag.text = "send it back" if f.open_now() else "attack"
	if tag.visible:
		tag.reset_size()
	if force:
		tag.show()
		tag.text = "click   attack"
		tag.reset_size()
		point_at(force.middle() + Vector3.RIGHT * 0.9)
	if is_instance_valid(game.pike):
		$boss/bar.value = lerp($boss/bar.value, float(game.pike.hp), 1.0 - exp(-9.0 * dt))

func point_at(p):
	if cam.is_position_behind(p):
		tag.hide()
		return
	var at = cam.unproject_position(p) + Vector2(16, -tag.size.y / 2)
	var wide = get_viewport().get_visible_rect().size.x
	if at.x + tag.size.x > wide - 20:
		at.x = cam.unproject_position(p - Vector3.RIGHT * 2.0).x - tag.size.x - 10
	tag.position = at
