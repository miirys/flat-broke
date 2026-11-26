extends Room

var put_in = false

var riding = false

@onready var hanne = $people/hanne

func start():
	ball.slammed.connect(slam)
	$through.monitoring = false
	Talk.cue.connect(cue)

func cue(n):
	match n:
		"eyes_at_door":
			Snd.play("blink", 0.8)
		"hanne_unflat":
			hanne.go("mad")
			hanne.squish = Vector2(1.5, 0.15)
			create_tween().tween_property(hanne, "squish", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			Fx.bits(hanne.global_position + Vector3.UP * 1.5, Color("63cf92"), 14, 5.0)
			Snd.play("flat", 0.8)
		"ears_up":
			hanne.go("shy")
			Snd.play("blink", 1.3)
		"helmet_on":
			riding = true
			hanne.go("happy")
			Snd.play("jump")
			var t = create_tween()
			t.tween_property(ball, "global_position", head() + Vector3.UP * 1.4, 0.3).set_ease(Tween.EASE_OUT)
			t.tween_property(ball, "global_position", head(), 0.18).set_ease(Tween.EASE_IN)
			t.tween_callback(Snd.play.bind("bounce", 0.9))
		"threshold":
			Snd.play("step", 0.8)
		"rain_hold":
			Fx.bump(0.15)

func head():
	return hanne.global_position + Vector3.UP * 3.1

func _on_door_spot():
	ball.frozen = true
	await Talk.say("door")
	ball.frozen = false

func _process(dt):
	super(dt)
	if riding:
		ball.global_position = head()
		ball.vel = Vector3.ZERO
	if not put_in:
		var p = ball.get_global_transform_interpolated().origin + Vector3(0, 1.3, 0)
		$cell.global_position = $cell.global_position.lerp(p, 12 * dt)

func slam(at):
	if put_in or abs(at.x - $painting.global_position.x) > 3.4:
		return
	put_in = true
	safe = Vector3(23, 3, 0)
	safe_flat = false
	ball.frozen = true
	Fx.time_out(200)
	var t = create_tween()
	t.tween_property($cell, "global_position", $socket.global_position, 0.35).set_trans(Tween.TRANS_BACK)
	await wait(0.5)
	Snd.cut()
	cam.shot = $look_flat
	await wait(1.0)
	$anim.play("door_comes_back")
	await $anim.animation_finished
	Fx.bits($cell.global_position, Color("63b8ff"), 12, 4.0)
	$cell.hide()
	$stop/shape.set_deferred("disabled", true)
	cam.yaw = 0.0
	cam.shot = $look
	Dim.set_flat(false, 0.0, 1.6)
	Snd.music("out", 2.5)
	$people.show()
	await wait(2.6)
	await Talk.say("open")
	cam.shot = null
	if riding:
		# she walks you out, you dont get a say in it
		hanne.go("idle")
		var walk = create_tween()
		walk.tween_property(hanne, "global_position", $through.global_position + Vector3(0, -1.5, 1.2), 3.2)
		await walk.finished
		_on_through()
		return
	ball.frozen = false
	$through.monitoring = true

func _on_through():
	ball.frozen = true
	await Talk.say("end")
	await game.hud.fade(1.0, 2.4).finished
	game.the_end()
