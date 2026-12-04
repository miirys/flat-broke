extends CanvasLayer

const FADE = 4.5

var over = false

func start(_secs, _deaths, _mana):
	show()
	create_tween().tween_property($black, "modulate:a", 1.0, FADE).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(FADE).timeout
	Snd.music("", 1.5)
	await get_tree().create_timer(0.8).timeout
	await $credits.roll()
	over = true
	await get_tree().create_timer(0.5).timeout
	get_tree().reload_current_scene()
