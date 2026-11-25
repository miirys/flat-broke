extends Node2D

var flying = false
var power = 0

func step(dt, hero, boss):
	if flying:
		position = position.move_toward(boss.position, dt * 184.0)
		if position.distance_to(boss.position) < 12.0:
			boss.unlock(power)
		return
	if hero.strikes(self, 12.0):
		if hero.banks:
			flying = true
			power = hero.banks
			hero.hit_stop = 0.048
			Snd.play("parry", 1.2)
		else:
			var normal = position.direction_to(hero.position)
			if hero.dash.dot(normal) < 0.0:
				hero.bounce(normal)
				hero.hits[self] = true
			else:
				hero.stop()
			Snd.play("clang", 1.12)
	elif hero.position.distance_to(position) < 9.0 and hero.left <= 0.0:
		hero.position = hero.start
