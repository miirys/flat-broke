extends CanvasLayer

var game
var ball
var cam
var foe
var hint_t = 0.0
var force = null
var fade_in
var loading = false
var last_lit = -2
var shiver = false
var tag_word = ""
var tag_on = null
var tag_from = Vector2.ZERO
var glide = 1.0
var was_hot = false
var mana_shown = -1.0
var mana_was = -1

@onready var stats = $stats
@onready var tag = $tag
@onready var tip = $tip
@onready var menu = $Menu
@onready var loader = $Menu/Loading
@onready var flames = [$stats/Flame0, $stats/Flame1, $stats/Flame2, $stats/Flame3, $stats/Flame4,
	$stats/Flame5, $stats/Flame6, $stats/Flame7, $stats/Flame8, $stats/Flame9]

func start(g):
	game = g
	ball = g.ball
	cam = g.cam
	menu.bound = game
	menu.start.connect(game.begin)
	menu.new_game.connect(game.fresh)
	menu.restart_room.connect(restart)
	menu.to_title.connect(to_title)
	loading = true
	loader.start(Set.reduce_motion)
	menu.title()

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
	if not s.is_empty() and not Set.reduce_motion:
		$Quest.play("goal")
	else:
		$quest.modulate.a = 1.0

func hint(s, secs = 5.0):
	tip.get_node("Text").text = Set.fill(s)
	hint_t = secs
	if not Set.reduce_motion:
		$Notice.stop()
		$Notice.play("notice")
	else:
		tip.modulate.a = 1.0

func fade(to, secs):
	if loading and to == 0.0:
		loading = false
		loader.done(Set.reduce_motion)
	var t = create_tween().set_ignore_time_scale()
	t.tween_property($fade, "color:a", to, secs)
	return t

func boss(p):
	foe = p
	$boss.hide()
	if p:
		$boss/name.text = p.title
		$boss/bar.max_value = p.full
		$boss/bar.value = p.hp

func _process(dt):
	if not ball:
		return
	if not game.playing:
		menu.playing = false
	menu.can_restart = game.playing and not ball.frozen and not Talk.open
	var on = game.playing and not Talk.open and not menu.is_open and not ball.frozen
	stats.visible = on
	$quest.visible = on and not $quest/Text.text.is_empty()
	hint_t -= dt
	tip.visible = on and hint_t > 0.0
	$boss.visible = on and is_instance_valid(foe)
	if force and game.playing and not Talk.open and not menu.is_open:
		point_at("attack", force.middle())
	elif on and is_instance_valid(ball.target):
		tag_target(ball.target, dt)
	else:
		point_at("")
	if not on:
		return
	var last = ceili(ball.hp / 10.0) - 1
	var move = not Set.reduce_motion
	if last != last_lit or move != shiver:
		for i in flames.size():
			var fire = flames[i]
			fire.modulate = Color("53445e") if i > last else Color.WHITE
			fire.get_node("Motion").play("shiver" if move and i == last else "still")
		last_lit = last
		shiver = move
	$stats/HP.text = "%d hp" % ball.hp
	if mana_was != game.mana:
		if mana_was >= 0 and not Set.reduce_motion:
			$Cell.stop()
			$Cell.play("jiggle")
		if mana_shown < 0.0:
			mana_shown = game.mana
		mana_was = game.mana
	mana_shown = move_toward(mana_shown, game.mana, 14.0 * dt)
	$stats/Cell.value = mana_shown
	$stats/Mana.text = "mana %d%%" % roundi(mana_shown)
	$stats/combo.visible = ball.combo > 1
	$stats/combo.text = "%d combo" % ball.combo
	if $boss.visible:
		$boss/bar.value = lerpf($boss/bar.value, float(foe.hp), minf(9.0 * dt, 1.0))

func point_at(word, near = null):
	var p = ball.global_position + Vector3.UP * 1.45
	if near != null:
		# sit between the helmet and the thing, on the helmet side
		var side = (ball.global_position - near) * Vector3(1, 0, 1)
		p = near + side.normalized() * 0.85
	if word != "" and cam.is_position_behind(p):
		word = ""
	if word == "":
		if tag_word != "":
			tag_word = ""
			tag_on = null
			was_hot = false
			if fade_in:
				fade_in.kill()
			if Set.reduce_motion:
				tag.hide()
			elif not $tag/body/Word.visible:
				fade_in = create_tween().set_ignore_time_scale()
				fade_in.tween_property(tag, "modulate:a", 0.0, 0.12)
				fade_in.tween_callback(tag.hide)
			else:
				$TagPop.speed_scale = 1.0 / maxf(Engine.time_scale, 0.01)
				$TagPop.play("out")
		return
	var at = cam.unproject_position(p)
	tag_on = null
	$tag/body.modulate.a = 1.0
	$tag/body.scale = Vector2.ONE
	$tag/body/Word.modulate = Color.WHITE
	$tag/body/Word.visible = true
	$tag/body/Key.modulate = Color.WHITE
	if $tag/body/Word.get_theme_font_size("font_size") != 22:
		$tag/body/Word.add_theme_font_size_override("font_size", 22)
	$tag/body/Word.text = word
	var edge = get_viewport().get_visible_rect().grow(-40)
	if near != null:
		var right = $tag/body/Word.offset_left + $tag/body/Word.get_minimum_size().x
		if cam.unproject_position(near).x > at.x:
			at.x -= right + 8.0
		else:
			at.x += 44.0
		edge.end.x -= right
	else:
		var top = cam.unproject_position(ball.global_position + Vector3.UP * 0.5)
		at.y = minf(at.y, top.y - 34.0)
	tag.position = at.clamp(edge.position, edge.end).round()
	$TagPop.speed_scale = 1.0 / maxf(Engine.time_scale, 0.01)
	pop_tag(word)

func pop_tag(word, quiet = false):
	if tag_word == "":
		if fade_in:
			fade_in.kill()
		tag.show()
		if Set.reduce_motion:
			tag.scale = Vector2.ONE
			tag.modulate.a = 1.0
		elif quiet:
			$TagPop.stop()
			tag.scale = Vector2.ONE
			tag.modulate.a = 0.0
			if fade_in:
				fade_in.kill()
			fade_in = create_tween().set_ignore_time_scale()
			fade_in.tween_property(tag, "modulate:a", 1.0, 0.15)
		else:
			$TagPop.play("in")
	tag_word = word

func tag_target(it, dt):
	var p = it.middle() + Vector3.UP * (it.girth + 0.55)
	if cam.is_position_behind(p):
		point_at("")
		return
	var word = $tag/body/Word
	var quiet = it != foe
	var bright = (0.7 if quiet else 1.0) if ball.charged else (0.3 if quiet else 0.55)
	word.visible = not quiet
	if tag_word == "":
		$tag/body.scale = Vector2.ONE
		$tag/body.modulate.a = bright
	var px = 22 if Set.big_text else 18
	if word.get_theme_font_size("font_size") != px:
		word.add_theme_font_size_override("font_size", px)
	var parry = it.open_now()
	var hot = parry and ball.charged and ball.wind <= 0.0
	if hot and not was_hot and tag_word != "" and not Set.reduce_motion and not quiet:
		$tag/body.scale = Vector2(1.25, 1.25)
	was_hot = hot
	word.text = "parry" if parry else "attack"
	word.modulate = Color("ffd76a") if hot else Color.WHITE
	$tag/body/Key.modulate = Color("ffd76a") if hot and quiet else Color.WHITE
	var real = dt / maxf(Engine.time_scale, 0.01)
	$tag/body.scale = $tag/body.scale.lerp(Vector2.ONE, 1.0 - exp(-10.0 * real))
	var grow = $tag/body.scale.x
	var right = (word.offset_left + word.get_minimum_size().x) * grow if not quiet else 6.0 * grow
	var at = cam.unproject_position(p) - Vector2((right - 40.0 * grow) * 0.5, 0)
	var edge = get_viewport().get_visible_rect().grow(-40)
	edge.position.x += 40 * grow
	edge.end.x -= right
	at = at.clamp(edge.position, edge.end)
	if tag_word == "" or Set.reduce_motion:
		glide = 1.0
	elif it != tag_on:
		tag_from = tag.position
		glide = 1.0 if hot else 0.0
	tag_on = it
	glide = 1.0 if hot else minf(glide + real / 0.12, 1.0)
	tag.position = tag_from.lerp(at, smoothstep(0.0, 1.0, glide)).round()
	var body = $tag/body
	body.modulate.a = move_toward(body.modulate.a, bright, real * 6.0)
	$TagPop.speed_scale = 1.0 / maxf(Engine.time_scale, 0.01)
	pop_tag(word.text, quiet)
