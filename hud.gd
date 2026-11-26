extends CanvasLayer

var game
var ball
var cam
var foe
var hint_t = 0.0
var force = null
var loading = false
var warm = 0.0
var last_lit = -2
var shiver = false

@onready var stats = $stats
@onready var tag = $tag
@onready var tip = $tip
@onready var menu = $Menu
var settings = Set
@onready var loader = $Menu/Loading
@onready var flames = [$stats/Flame0, $stats/Flame1, $stats/Flame2, $stats/Flame3, $stats/Flame4,
	$stats/Flame5, $stats/Flame6, $stats/Flame7, $stats/Flame8, $stats/Flame9]

func start(g):
	game = g
	ball = g.ball
	cam = g.cam
	menu.bound = game
	menu.start.connect(begin)
	menu.restart_room.connect(restart)
	menu.to_title.connect(to_title)
	loading = true
	loader.show()
	loader.pay(0.0)
	menu.title()

func begin():
	game.begin()

func restart():
	if not is_instance_valid(game.room):
		return
	game.room.again()
	game.room.go_back()
	ball.hp = 100
	ball.target = null
	ball.ghost = 1.5
	cam.snap()

func to_title():
	Snd.cut()
	Talk.stop()
	get_tree().reload_current_scene.call_deferred()

func goal(s):
	$quest/Text.text = s
	if not s.is_empty() and not settings.reduce_motion:
		$Quest.play("goal")
	else:
		$quest.modulate.a = 1.0

func hint(s, secs = 5.0):
	tip.get_node("Text").text = s
	hint_t = secs
	if not settings.reduce_motion:
		$Notice.stop()
		$Notice.play("notice")
	else:
		tip.modulate.a = 1.0

func fade(to, secs):
	if loading and to == 0.0:
		loading = false
		loader.done(settings.reduce_motion)
	var t = create_tween().set_ignore_time_scale()
	t.tween_property($fade, "color:a", to, secs)
	return t

func boss(p):
	foe = p
	$boss.hide()
	if is_instance_valid(p):
		$boss/name.text = p.title
		$boss/bar.max_value = p.full
		$boss/bar.value = p.hp

func _process(dt):
	if not ball:
		return
	if loading:
		warm += dt
		loader.pay(minf(warm / 0.8, 0.92))
	if not game.playing:
		menu.playing = false
	menu.can_restart = game.playing and not ball.frozen and not Talk.open
	var on = game.playing and not Talk.open and not menu.is_open and not ball.frozen
	stats.visible = on
	$quest.visible = on and not $quest/Text.text.is_empty()
	hint_t -= dt
	tip.visible = on and hint_t > 0.0
	$boss.visible = on and is_instance_valid(foe)
	tag.hide()
	if not on:
		return
	var last = ceili(ball.hp / 10.0) - 1
	var move = not settings.reduce_motion
	if last != last_lit or move != shiver:
		for i in flames.size():
			var fire = flames[i]
			fire.modulate = Color("53445e") if i > last else Color.WHITE
			fire.get_node("Motion").play("shiver" if move and i == last else "still")
		last_lit = last
		shiver = move
	$stats/HP.text = "%d hp" % ball.hp
	$stats/Mana.text = "mana %d%%" % game.mana
	$stats/combo.visible = ball.combo > 1
	$stats/combo.text = "%d combo" % ball.combo
	if $boss.visible:
		$boss/bar.value = lerpf($boss/bar.value, float(foe.hp), minf(9.0 * dt, 1.0))
	if is_instance_valid(force):
		point_at(force, 0.55, "attack")
	elif is_instance_valid(ball.target) and ball.charged and not ball.frozen:
		point_at(ball.target, ball.target.girth, "parry" if ball.target.open_now() else "attack")

func point_at(target, girth, action):
	var p = target.middle()
	if cam.is_position_behind(p):
		return
	var at = cam.unproject_position(p)
	var edge = get_viewport().get_visible_rect().grow(-36)
	if not edge.has_point(at):
		return
	var right = cam.unproject_position(p + cam.global_basis.x * girth)
	var half = clampf(at.distance_to(right), 27.0, 102.0)
	var size_now = Vector2(half * 2.0 + 18.0, half * 2.0 + 12.0)
	var at_rect = (at - size_now * 0.5).clamp(edge.position, edge.end - size_now)
	tag.follow(Rect2(at_rect, size_now), false, false)
	tag.get_node("Key").text = "J / click  " + action
