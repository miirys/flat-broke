extends Room

var put_in = false

func start():
	ball.slammed.connect(slam)
	$door_spot.entered.connect(tell)
	$through.entered.connect(home)
	$through.monitoring = false
	$ida.hide()
	$pike.hide()

func tell():
	ball.frozen = true
	await Talk.say("door")
	ball.frozen = false
	game.hud.hint("jump by the painting, then click to dive", 9.0)

func wait(s):
	await get_tree().create_timer(s, false).timeout

func _process(dt):
	if not put_in:
		var p = ball.get_global_transform_interpolated().origin + Vector3(0, 0.95, 0)
		$cell.global_position = $cell.global_position.lerp(p, 1.0 - exp(-12.0 * dt))
		$cell.rotation.y += dt * 2.0

func slam(at):
	if put_in or abs(at.x - $painting.global_position.x) > 3.2:
		return
	put_in = true
	safe = Vector3(-6, 2, 1)
	safe_flat = false
	ball.frozen = true
	Fx.time_out(200)
	var t = create_tween()
	t.tween_property($cell, "global_position", $socket.global_position, 0.35).set_trans(Tween.TRANS_BACK)
	await wait(0.5)
	Snd.cut()
	Snd.play("crystal")
	cam.shot = $look_flat
	await wait(1.0)
	Snd.play("click")
	await wait(0.4)
	Snd.play("click", 1.15)
	await wait(0.4)
	$painting.hide()
	$rain.show()
	$stop/shape.set_deferred("disabled", true)
	Dim.set_flat(false, 0.0, 1.4)
	cam.yaw = 0.0
	cam.shot = $look
	Fx.bump(0.6)
	Snd.music("out", 2.5)
	$ida.show()
	$pike.show()
	await wait(2.4)
	Talk.here = ["ida", "pike"]
	await Talk.say("open")
	cam.shot = null
	ball.frozen = false
	$through.monitoring = true
	game.hud.goal("")
	game.hud.hint("go on", 6.0)

func home():
	ball.frozen = true
	Snd.play("win")
	await game.hud.fade(1.0, 2.2).finished
	game.the_end()
