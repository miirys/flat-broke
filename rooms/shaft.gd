extends Room

var falling = false
var coin = 0

func start():
	ball.set_physics_process(false)
	ball.frozen = true
	cam.fall = 1.0
	ball.vel = Vector3.ZERO
	$end.entered.connect(land)

func begin():
	await Talk.say("intro")
	falling = true
	ball.set_physics_process(true)
	ball.frozen = false
	ball.vel = Vector3(0, -2, 0)
	Snd.play("gate", 0.8)
	game.hud.hint("wasd, mind the beams", 3.5)

func _process(dt):
	if not falling:
		ball.position.y = safe.y + sin(Time.get_ticks_msec() * 0.0014) * 0.35
		ball.spin.rotation.y += dt * 0.4

func _physics_process(_dt):
	if falling:
		ball.vel.y = max(ball.vel.y, -19.0)

func land():
	falling = false
	over = true
	game.load_room(1)
