extends Bones

# bolts bounce off walls twice. blinks away when you get too close to him

const ZAP = preload("res://zap.tscn")

var blink_wait = 0.0

func think(dt):
	blink_wait -= dt
	var d = to_ball()
	turn(d)
	match state:
		STAND:
			pic.go("idle")
			if sees():
				go(CHASE)
		CHASE:
			pic.go("idle")
			if d.length() < 3.2 and blink_wait <= 0.0 and not ball.frozen:
				blink()
			elif t > 1.0 and d.length() < sight * 1.4 and not ball.frozen:
				go(WINDUP)
				pic.again("cast")
		WINDUP:
			if t > windup:
				go(REST)
				shoot()
		REST:
			if t > 0.9:
				go(CHASE)
	return Vector3.ZERO

func blink():
	blink_wait = 3.0
	Snd.play("blink")
	Fx.bits(middle(), Color("b26eff"), 12, 5.0)
	var away = -to_ball().normalized() * 5.0
	if Dim.flat:
		away.z = 0
	var q = PhysicsRayQueryParameters3D.create(middle(), middle() + away, 1)
	var hit = get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		# wall behind him so he hops over you
		away = to_ball().normalized() * (to_ball().length() + 4.0)
	global_position += away
	Fx.bits(middle(), Color("b26eff"), 12, 5.0)

func shoot():
	for i in [-1, 1] if hp < full / 2 else [0]:
		var z = ZAP.instantiate()
		z.boss = self
		get_parent().add_child(z)
		z.global_position = middle() + to_ball().normalized() * 0.9
		var aim = ball.global_position - z.global_position
		if Dim.flat:
			aim.z = 0
			aim.y += i * 1.5
		else:
			aim = aim.rotated(Vector3.UP, i * 0.25)
		z.vel = aim.normalized() * 8.5
	Snd.play("bolt")
