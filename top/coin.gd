extends Node2D

var speed = Vector2.ZERO
var left = 0.0

func step(dt, hero, boss):
	left -= dt
	if left <= 0.0:
		return false
	position += speed * dt
	var p = position - boss.home
	if absf(p.x) >= 109.0:
		position.x = boss.home.x + signf(p.x) * 109.0
		speed.x *= -1
		Snd.play("click", 1.7, -19)
	if position.y <= 20.0 or position.y >= 124.0:
		position.y = clampf(position.y, 20.0, 124.0)
		speed.y *= -1
		Snd.play("click", 1.7, -19)
	if hero.position.distance_to(position) < 8.5:
		if hero.left <= 0.0:
			boss.cellar.take_hit(8, position)
			return false
	return true
