extends Room

var put_in = false

var riding = false
var hop

@onready var hanne = $people/hanne

func start():
	ball.slammed.connect(slam)
	$through.monitoring = false
	Talk.cue.connect(cue)
	warm()

# sky and rain hitch the first time theyre drawn
func warm():
	warming = true
	cam.shot = $look_flat
	await get_tree().process_frame
	await get_tree().process_frame
	if not put_in:
		cam.shot = null
		cam.snap()
	warming = false

func cue(n):
	match n:
		"hanne_unflat":
			hanne.go("mad")
			if not Set.reduce_motion:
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
			ball.set_physics_process(false)
			hop = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			hop.tween_property(ball, "global_position", head() + Vector3.UP * 1.4, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			hop.tween_property(ball, "global_position", head(), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			hop.tween_callback(Snd.play.bind("bounce", 0.9))
		"threshold":
			Snd.play("step", 0.8)
			# end.txt @at counts from here
			Snd.music("dawn", 1.0)
			Snd.tunes["dawn"].stream.loop = false
		"sleeve":
			cam.shot = $outside
			var r = game.rimmy
			r.follow = false
			r.pace = 3.6
			# round thru the door
			if r.global_position.z > -4.0:
				r.aim = $doorstep.global_position
				var i = 0
				while r.global_position.distance_to(r.aim) > 0.6 and i < 400:
					await get_tree().process_frame
					i += 1
			r.aim = hanne.global_position + Vector3(0.5, 0, 0.45)
			await wait(0.9)
			r.feel("happy")
			get_tree().create_timer(1.4).timeout.connect(r.feel.bind(""))
			if not Set.reduce_motion:
				r.pic.squish = Vector2(1.3, 0.75)
			create_tween().tween_property(r.pic, "squish", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"rain_hold":
			Fx.bump(0.15)
			Talk.hold()
			await wait(2.0)
			Talk.go()

func head():
	var p = hanne.global_position + Vector3.UP * 3.1 * hanne.squish.y * (1.0 - 0.18 * hanne.dip)
	# sit a bit in front of her or the sprites fight
	var to = (cam.global_position - p) * Vector3(1, 0, 1)
	return p + to.normalized() * 0.3

func _physics_process(_dt):
	if riding and not hop.is_running():
		ball.global_position = head()
		ball.vel = Vector3.ZERO

func _process(dt):
	super(dt)
	if not put_in:
		var p = ball.get_global_transform_interpolated().origin + Vector3(0, 1.3, 0)
		$cell.global_position = $cell.global_position.lerp(p, 12 * dt)

func slam(at):
	if put_in or abs(at.x - $painting.global_position.x) > 3.4:
		return
	if ball.dive_from - at.y < 2.6:
		rattle()
		return
	clack()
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
	hanne.go("idle")
	if riding:
		var r = game.rimmy
		r.follow = false
		r.pace = 3.6
		r.aim = $doorstep.global_position + Vector3(-1.2, 0, 0.6)
		var walk = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		walk.tween_callback(hanne.go.bind("walk"))
		walk.tween_property(hanne, "global_position", $doorstep.global_position, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		walk.tween_callback(hanne.go.bind("away"))
		walk.tween_property(hanne, "global_position", $through.global_position + Vector3(0, -1.5, 1.2), 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		walk.parallel().tween_property(hanne, "dip", 1.0, 0.7).set_trans(Tween.TRANS_SINE).set_delay(0.3)
		walk.parallel().tween_property(hanne, "dip", 0.0, 0.8).set_trans(Tween.TRANS_SINE).set_delay(1.8)
		await walk.finished
		hanne.go("idle")
		_on_through()
		return
	cam.shot = null
	ball.frozen = false
	$through.monitoring = true

func rattle():
	$anim.stop()
	$anim.play("rattle")
	Fx.bump(0.25)
	Fx.bits($cell.global_position, Color("70769c"), 4, 2.0)

func clack():
	Snd.play("hard", 1.25)
	Snd.play("clang", 0.6, -4.0)
	Fx.bump(0.6)

func _on_through():
	ball.frozen = true
	game.playing = false
	await Talk.say("end", true)
	game.the_end()
