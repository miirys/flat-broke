extends Bones

# max defence. plants the shield and you just come off it

var planted = 0.0

func think(dt):
	if state == CHASE and planted <= 0.0 and t > 1.4 and to_ball().length() < 5.0 and randf() < 0.02:
		planted = 2.2
		pic.again("plant")
		Snd.play("clang", 0.7, -6.0)
	if planted > 0.0:
		planted -= dt
		turn(to_ball())
		if planted < 0.6 and pic.animation != "bash":
			pic.again("bash")
			flash()
		if planted <= 0.0:
			open = false
			shove()
		return Vector3.ZERO
	return super(dt)

func shove():
	Snd.play("hard", 0.8)
	Fx.ring(global_position + Vector3.UP * 0.2, Color("d98558"), 3.4)
	Fx.bump(0.6)
	if to_ball().length() < 3.4 and abs(ball.global_position.y - global_position.y) < 1.6:
		ball.hurt(dmg, global_position)
	go(REST)

func front(who):
	return who.global_position.y < middle().y + tall * 0.6

func take(who):
	if not open and front(who) and (planted > 0.0 or state in [STAND, CHASE, WINDUP]):
		Snd.play("clang")
		Fx.number(middle(), "nope", Color("70769c"))
		return "block"
	planted = 0.0
	return super(who)

func whacked(who):
	if planted <= 0.0:
		super(who)
