extends Room

var started = false
var shown = 0
var above = false:
	set(on):
		if on == above:
			return
		above = on
		Dim.place(false, on, lane)
		overhead(on)
var thin = 0.0:
	set(k):
		thin = k
		Dim.show_k(k)
var side_mix = 0.0:
	set(k):
		side_mix = k
		thin = k
		cam.shot_k = 1.0 - k
var top_mix = 0.0:
	set(k):
		top_mix = k
		Dim.show_top(k)
var tear = 0.0:
	set(k):
		tear = k
		Dim.tear(k)

@onready var auditor = $auditor
@onready var giant = $giant
@onready var anim = $anim

func start():
	process_priority = 1
	$stone/low.collision_layer = 0
	auditor.hide()
	giant.hide()
	for palm in giant.palms:
		palm.collision_layer = 0
	Talk.cue.connect(cue)
	warm()

func warm():
	if DisplayServer.get_name() == "headless":
		return
	warming = true
	await RenderingServer.frame_pre_draw
	var crack = $tiles/tile3/crack
	var hand = auditor.get_node("hands/stamp_hand")
	var seal = hand.get_node("seal")
	# top down billboards hitch the first time, do them now while its black
	overhead(true)
	var was = cam.shot
	$stone/roof.rotation.x = -PI / 2
	cam.shot = $above
	cam.snap()
	auditor.show()
	for i in 2:
		await RenderingServer.frame_post_draw
	var props = [crack.get_node("top"), crack.get_node("face"), hand, auditor.pic, auditor.get_node("book"), auditor.get_node("hands/free_hand"), seal, $ledger, $print]
	var old = []
	var rect = get_viewport().get_visible_rect().size
	crack.show()
	for i in props.size():
		var pic = props[i]
		old.append(pic.transform)
		pic.global_transform = Transform3D(cam.global_basis, cam.project_position(rect * Vector2(0.14 + 0.09 * i, 0.47), 3.0))
		pic.show()
		pic.reset_physics_interpolation()
	for i in 2:
		await RenderingServer.frame_post_draw
	for i in props.size():
		props[i].transform = old[i]
		props[i].reset_physics_interpolation()
	$stone/roof.rotation.x = 0.0
	cam.shot = was
	cam.snap()
	auditor.hide()
	crack.hide()
	overhead(false)
	auditor.get_node("book").hide()
	seal.hide()
	$ledger.hide()
	$print.hide()
	warming = false

func cue(n):
	match n:
		"auditor_arrive", "seam_shut":
			auditor.global_position = auditor.home + Vector3(-1.6, 0, -5.1)
			auditor.reset_physics_interpolation()
			auditor.show()
			create_tween().tween_property(auditor, "global_position", auditor.home, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		"eyes_at_door":
			Snd.play("blink", 0.8)
		"stamp_return":
			auditor.pose("up")
		"hat_lift":
			anim.play("lift")
		"giant_brace":
			anim.play("brace")
		"frame_drop":
			Snd.play("clang", 0.62, -14.0)
		"floor_taken":
			rumble(0.8, 0.3)
		"brim_drop":
			if is_instance_valid(giant.brim):
				Fx.bits(giant.brim.get_node("brim").global_position, Color("86715f"), 10, 4.0)
		"brim_settle":
			if is_instance_valid(giant.brim):
				var t = create_tween()
				t.tween_property(giant.brim.get_node("brim/pic"), "rotation:z", 0.08, 0.15)
				t.tween_property(giant.brim.get_node("brim/pic"), "rotation:z", 0.0, 0.25)
		"giant_slide":
			Talk.hold()
			anim.play("sink")
			await anim.animation_finished
			Talk.go()

func meet():
	ball.frozen = true
	cam.shot = $look
	cam.shot_k = 1.0 if Set.reduce_motion else 0.001
	await wait(0.8)
	await Talk.say("door")
	Talk.here = ["auditor"]
	Snd.music("pike2", 1.5)
	await Talk.say("auditor")
	Snd.play("click")
	await wait(0.28)
	Snd.play("click", 1.15)
	await wait(0.12)
	crease()
	await wait(0.16)
	if not Set.reduce_motion:
		Snd.play("deep", 1.0, -2.0)
		cam.shot = $fold
		cam.shot_k = 1.0
		anim.play("open")
		await anim.animation_finished
	set_view(0)
	auditor.show()
	started = true
	safe_flat = false
	safe = $fight_safe.position
	fight(auditor)

func turn(mode):
	Snd.play("flat" if mode != 0 else "deep", 1.0, -2.0)
	Snd.play("fold", 1.0, -6.0)
	if not Set.reduce_motion:
		if Dim.flat:
			cam.shot = $wide
			cam.shot_k = 0.0
			anim.play_backwards("side")
			await anim.animation_finished
			set_view(0)
		if above or mode == 2:
			cam.shot = $fold
			anim.play("top" if mode == 2 else "down")
			await anim.animation_finished
			if mode == 1:
				set_view(0)
		if mode == 1:
			anim.play("side")
			await anim.animation_finished
	set_view(mode)

func set_view(mode):
	above = mode == 2
	Dim.place(mode == 1, above, lane)
	top_mix = float(above)
	side_mix = float(mode == 1)
	tear = 0.0
	$stone/roof.rotation.x = -PI / 2 if above else 0.0
	cam.yaw = 0.0
	cam.shot = [$wide, null, $above][mode]
	ball.wide_view = mode != 1

func _process(dt):
	super(dt)
	if above:
		$front.hide()

func overhead(on):
	var bill = BaseMaterial3D.BILLBOARD_ENABLED if on else BaseMaterial3D.BILLBOARD_FIXED_Y
	for item in [auditor.pic, auditor.get_node("book"), auditor.get_node("hands/free_hand"), auditor.get_node("hands/stamp_hand")]:
		item.billboard = bill

func fight(who):
	game.pike = who
	game.hud.boss(who)
	Snd.music("pike2" if who == auditor else "pike3", 0.4)
	ball.frozen = false
	who.waiting = false

func go_back():
	if not started:
		super()
		return
	falls += 1
	ball.put(safe)

func again():
	if not started:
		return
	anim.stop()
	game.pike.again()
	shown = 0
	safe_flat = game.pike == giant
	safe = $giant_safe.position if safe_flat else $fight_safe.position
	set_view(int(safe_flat))

func auditor_view(_flat_now):
	ball.frozen = true
	await turn(auditor.mode)
	if auditor.phase > shown:
		shown = auditor.phase
		if shown == 1:
			await Talk.say("auditor_half")
		else:
			await Talk.say("auditor_top")
	ball.frozen = false

func _on_auditor_beaten():
	ball.frozen = true
	Snd.cut()
	game.hud.boss(null)
	await wait(0.45)
	await Talk.say("auditor_down")
	auditor.hide()
	$ledger/ink.visible = auditor.inked
	if not Dim.flat:
		await turn(1)
	giant.again()
	safe_flat = true
	safe = $giant_safe.position
	ball.put(safe)
	anim.play("rise")
	await anim.animation_finished
	for palm in giant.palms:
		palm.collision_layer = 1
	await Talk.say("giant")
	if anim.is_playing():
		await anim.animation_finished
	fight(giant)

func _on_giant_half():
	ball.frozen = true
	await Talk.say("giant_half")
	ball.frozen = false

func _on_hat_landed():
	Talk.say("giant_hat")

func _on_giant_beaten():
	ball.frozen = true
	Snd.cut()
	game.hud.boss(null)
	game.pike = null
	for palm in giant.palms:
		palm.collision_layer = 0
	await Talk.say("giant_down")
	finish()

func crease():
	$crease/anim.play("soft" if Set.reduce_motion else "fold")

func rumble(pitch, shake):
	Snd.play("rumble", pitch)
	Fx.bump(shake)

func ledger_lands():
	Snd.play("scrape", 1.45)

