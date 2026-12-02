extends Room

# hand lives up here

var started = false
var dropping = false
var high = 0.0

@onready var hand = $hand

func start():
	$hatch.hide()
	$hatch.collision_layer = 0
	hand.hide()
	hand.notice.connect(game.hud.hint)
	$boss.entered.connect(meet)
	Talk.cue.connect(cue)

func cue(n):
	match n:
		"hand_at_window":
			Snd.play("scrape", 0.8)
		"sidefall":
			Fx.bump(0.4)
			lane = $fight.global_position.z
			safe_flat = true
			cam.shot = null
			Dim.set_flat(true, lane)
		"up_return":
			Snd.play("scrape", 0.8)
			safe_flat = false
			Dim.set_flat(false, lane)
		"hand_wave":
			Talk.hold()
			# leans the bent one on the sill first
			hand.pose("sill")
			Snd.play("scrape", 1.4, -10.0)
			await wait(0.8)
			hand.pose("point")
			Snd.play("click", 0.7)
			await wait(0.9)
			Talk.go()

func meet():
	ball.frozen = true
	$hatch.shut()
	hand.show()
	hand.again()
	look_at_it()
	await wait(1.2)
	await Talk.say("hand")
	started = true
	safe = $fight.global_position
	game.pike = hand
	game.hud.boss(hand)
	game.hud.goal("get it off the door")
	Snd.music("pike2", 0.4)
	ball.frozen = false
	hand.waiting = false

# fell off the climb
func _physics_process(_dt):
	if started or dropping or ball.frozen or safe.y < 5.0:
		return
	var y = ball.global_position.y
	if ball.ground > 0.1:
		high = max(high, y)
		return
	if y < 1.2 and high > 6.0:
		drop_back()
	high = y

func drop_back():
	dropping = true
	ball.frozen = true
	await game.hud.fade(1.0, 0.25).finished
	go_back()
	cam.snap()
	game.hud.fade(0.0, 0.35)
	ball.frozen = false
	dropping = false

func look_at_it():
	cam.shot = null if Dim.flat else $look
	cam.yaw = 0.0
	ball.wide_view = true

func again():
	if started and hand.hp > 0:
		hand.again()
		look_at_it()

func _on_hand_beaten():
	ball.frozen = true
	Snd.cut()
	Fx.time_out(300)
	Fx.star(hand.middle(), 4.0)
	game.hud.boss(null)
	game.pike = null
	await wait(1.2)
	await Talk.say("hand_down")
	hand.hide()
	cam.shot = null
	ball.wide_view = false
	Snd.music(tune)
	game.hud.goal("through the door")
	ball.frozen = false
	$door.open()
	$lamp8.show()
