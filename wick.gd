extends Bones

# walks up to you and goes off. hit him and he goes off somewhere else

var fuse = -1.0
var kicked = false

func think(dt):
	var d = to_ball()
	turn(d)
	if fuse > 0.0:
		fuse -= dt
		pic.go("fuse")
		if fuse <= 0.0:
			boom()
		return Vector3.ZERO if kicked else d.normalized() * speed * 0.6
	if state == STAND:
		pic.go("idle")
		if sees():
			go(CHASE)
	elif state == CHASE:
		pic.go("walk")
		if d.length() < 2.6 and abs(ball.global_position.y - global_position.y) < 3.0:
			light(0.9)
		return d.normalized() * speed
	return Vector3.ZERO

func light(secs):
	fuse = secs
	Snd.play("fuse")

func take(who):
	boot(who)
	return "hit"

func shocked(who):
	boot(who)

func whacked(who):
	boot(who)

func boot(who):
	kicked = true
	var away = (global_position - who.global_position) * Vector3(1, 0, 1)
	pushed = away.normalized() * 15.0
	velocity.y = 5.0
	pic.hit = 1.0
	Snd.play("hit", 1.3)
	if fuse < 0.0:
		light(0.6)
	go(CHASE)

func boom():
	fuse = -1.0
	Snd.play("boom")
	Fx.star(middle(), 5.0)
	Fx.ring(global_position + Vector3.UP * 0.3, Color("f2a63b"), 4.0)
	Fx.bits(middle(), Color("d98558"), 18, 8.0)
	Fx.bump(0.9)
	if not kicked and ball.global_position.distance_to(middle()) < 2.8:
		ball.hurt(22, global_position)
	for f in get_tree().get_nodes_in_group("foes"):
		if f != self and f.can_hit() and f.middle().distance_to(middle()) < 3.2:
			f.lose(self, 26, true)
	go(DEAD)
	remove_from_group("foes")
	fell.emit()
	queue_free()
