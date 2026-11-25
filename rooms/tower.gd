extends Room

# hand lives up here

var started = false

func start():
	$boss.entered.connect(meet)

func meet():
	ball.frozen = true
	await Talk.say("hand")
	started = true
	safe = Vector3(0, 22.4, 1)
	game.pike = $hand
	game.hud.boss($hand)
	Snd.music("pike2", 0.4)
	ball.frozen = false
	$hand.waiting = false

func again():
	if started:
		$hand.again()

func _on_hand_beaten():
	ball.frozen = true
	Snd.cut()
	game.hud.boss(null)
	game.pike = null
	await wait(1.2)
	await Talk.say("hand_down")
	Snd.music(tune)
	ball.frozen = false
	$door.open()
