extends Bones

# hangs about up there. grabs you if you walk under

@export var drop = 4.0

var got = false
var y0 = 0.0
var wait = 0.0

func setup():
	y0 = global_position.y

func middle():
	return pic.global_position + Vector3.DOWN * 2.0

func grip():
	return middle() + Vector3.DOWN * 0.5

func _physics_process(dt):
	t += dt
	wait -= dt
	var d = to_ball()
	match state:
		STAND, CHASE:
			pic.go("idle")
			pic.position.y = lerp(pic.position.y, 0.0, 3 * dt)
			if wait <= 0.0 and d.length() < 1.6 and ball.global_position.y < y0 and not ball.frozen:
				go(WINDUP)
				pic.again("up")
				Snd.play("chain", 1.2, -6.0)
		WINDUP:
			if t > 0.45:
				go(SWING)
				pic.again("drop")
				Snd.play("grab", 0.8)
		SWING:
			pic.position.y = max(-drop, pic.position.y - 22.0 * dt)
			if not got and ball.global_position.distance_to(middle()) < 1.3 and ball.ghost <= 0.0:
				grab()
			if t > 0.6:
				go(REST)
		REST:
			pic.position.y = lerp(pic.position.y, 0.0, 2 * dt)
			if got and t > 0.8:
				t = 0.0
				ball.hp = max(1, ball.hp - 5)
				Snd.play("hurt", 1.2, -6.0)
			if not got and t > 1.2:
				wait = 0.8
				go(STAND)
		HURT:
			if t > 0.5:
				go(REST)

func grab():
	got = true
	ball.held_by = self
	ball.mash = 0
	pic.again("shut")
	Snd.play("grab")
	Fx.bump(0.5)
	get_parent().game.hud.hint("mash space")

func let_me_go():
	got = false
	lose(ball, 14, true)

func lose(who, n, big):
	if got and who != ball:
		return
	super(who, n, big)

func die():
	if ball.held_by == self:
		ball.held_by = null
	go(DEAD)
	remove_from_group("foes")
	collision_layer = 0
	bar.hide()
	pic.again("shut")
	Snd.play("grab", 0.6)
	fell.emit()
	var t2 = create_tween()
	t2.tween_property(pic, "position:y", 4.0, 0.5)
	t2.tween_callback(queue_free)
