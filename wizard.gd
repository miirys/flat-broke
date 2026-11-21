extends Bones

const BOLT = preload("res://zap.tscn")

func think(dt):
	var d = to_ball()
	match state:
		STAND, CHASE:
			turn(d, dt)
			play("Idle_Combat")
			if state == STAND and ready_to_fight():
				go(CHASE)
			if state == CHASE and d.length() < 4.0 and not ball.frozen:
				play("Walking_D_Skeletons", 0.2, 1.4)
				return -d.normalized() * speed
			if state == CHASE and t > 1.1 and d.length() < sight * 1.4 and not ball.frozen:
				go(WINDUP)
				play("Spellcast_Shoot", 0.1, 0.7)
		WINDUP:
			turn(d, dt)
			if t > windup:
				go(REST)
				shoot()
		REST:
			if t > 1.0:
				go(CHASE)
	return Vector3.ZERO

func shoot():
	var b = BOLT.instantiate()
	b.owner_foe = self
	get_parent().add_child(b)
	b.global_position = middle() + to_ball().normalized() * 0.9
	var aim = ball.global_position - b.global_position
	if Dim.flat:
		aim.z = 0
	b.vel = aim.normalized() * 8.5
	Snd.play("bolt")
