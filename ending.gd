extends CanvasLayer

func start(secs, deaths, mana):
	show()
	$time.text = "%d:%02d" % [int(secs) / 60, int(secs) % 60]
	$deaths.text = "came back %d times" % deaths
	$mana.text = "dungeon has %d%% left" % mana
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$anim.play("in")

func _unhandled_key_input(e):
	if visible and e.pressed and not e.echo and e.physical_keycode == KEY_R:
		Snd.cut()
		get_tree().reload_current_scene()
