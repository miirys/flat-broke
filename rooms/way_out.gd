extends Room

var put_in = false

func start():
	ball.slammed.connect(slam)
	$through.monitoring = false

func _on_door_spot():
	ball.frozen = true
	await Talk.say("door")
	ball.frozen = false

func _process(dt):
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
	$stop/shape.set_deferred("disabled", true)
	cam.yaw = 0.0
	cam.shot = $look
	Dim.set_flat(false, 0.0, 1.6)
	Snd.music("out", 2.5)
	$people.show()
	await wait(2.6)
	await Talk.say("open")
	cam.shot = null
	ball.frozen = false
	$through.monitoring = true

func _on_through():
	ball.frozen = true
	await Talk.say("end")
	await game.hud.fade(1.0, 2.4).finished
	game.the_end()
