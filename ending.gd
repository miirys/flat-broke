extends CanvasLayer

const FADE = 4.5

var over = false

func start(secs, deaths, mana):
	show()
	$time.text = "%d:%02d" % [int(secs) / 60, int(secs) % 60]
	$deaths.text = "came back %d times" % deaths
	$mana.text = "dungeon has %d%% left" % mana
	create_tween().tween_property($black, "modulate:a", 1.0, FADE).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(FADE).timeout
	# dawn rings out on black first
	var dawn = Snd.tunes.get("dawn")
	while dawn and dawn.playing:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	await $credits.roll()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$anim.play("in")
	over = true

func _unhandled_key_input(e):
	if over and e.pressed and not e.echo and e.physical_keycode == KEY_R:
		Snd.cut()
		get_tree().reload_current_scene()
