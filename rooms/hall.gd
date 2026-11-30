extends Room

# paintings are people. dont look too long

var told = false

func start():
	Talk.cue.connect(cue)

func cue(n):
	match n:
		"painting_mouth":
			var t = create_tween().set_loops(2)
			t.tween_property($painting, "scale:y", 0.97, 0.12)
			t.tween_property($painting, "scale:y", 1.0, 0.12)

func finish():
	if $nail.used and not told:
		told = true
		await Talk.say("hall_exit")
	super()
