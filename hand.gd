extends Boss

const WAVE = preload("res://fx/boss_wave.tscn")
const FIRST = ["slap", "drop", "flick", "grab", "drum", "eye"]
const SECOND = ["thumb", "flick", "drop", "eye", "grab", "drum", "slap"]

var from = Vector3.ZERO
var beat = 0
var opened = false
var drop_locked = false

@onready var thumb = $thumb

func again():
	release_grab()
	super()
	t = -1.76
	opened = false
	thumb.hide()
	$entry.play("crawl")

func pick():
	opened = false
	beat = 0
	drop_locked = false
	var list = SECOND if phase else FIRST
	var next = list[turn % list.size()]
	turn += 1
	match next:
		"slap":
			cue(next, "fist", "scrape", 1.16, 0.54, 2.85)
		"drop":
			cue(next, "fist", "rumble", 1.32, 0.6, 2.85)
		"flick":
			cue(next, "point", "click", 0.84, 1.34, 1.95)
		"grab":
			cue(next, "slap", "grab", 1.05, 2.75, 2.2)
		"drum":
			cue(next, "point", "step", 0.95, 1.55, 2.0)
		"eye":
			cue(next, "point", "alert", 0.76, 0.4, 2.45)
		"thumb":
			cue(next, "fist", "window", 1.24, 0.64, 2.2)
			thumb.show()
			thumb.play("point")
			$approach.play("climb")
			thumb.global_position = Vector3(clampf(aim.x, -4.4, 4.4), home.y + 0.75, mid.z + reach.y)

func tell(dt):
	if move == "drop" and not drop_locked:
		aim = feet()
		aim = keep(aim)
		drop_locked = t >= wind - 0.48
		global_position = global_position.lerp(aim + Vector3.UP * 4.0, 10 * dt)
		if not mark:
			circle(aim, 2.05)
		mark.global_position = aim + Vector3.UP * 0.055
	if not marked and t >= wind - 0.48:
		marked = true
		aim = feet() if move != "drop" else aim
		match move:
			"slap", "grab":
				lane_mark(center, aim, 1.35)
			"thumb":
				lane_mark(floor_at(thumb.global_position), aim, 1.35)
			"drum":
				circle(center, 0.95)

func cast():
	from = global_position
	match move:
		"flick":
			pose("point", 1.45)
			flick()
		"slap", "grab", "drop":
			pose("slap", 1.4)
		"thumb":
			thumb.play("slap")
		"eye":
			pose("idle")
			flash()

func act(_dt):
	match move:
		"slap", "grab", "drop", "thumb":
			var k = clampf(t / 0.38, 0.0, 1.0)
			if move == "thumb":
				thumb.global_position = thumb.global_position.lerp(aim + Vector3.UP * 0.75, 0.13)
			else:
				global_position = from.lerp(aim, k)
			if beat == 0 and k >= 1.0:
				beat = 1
				impact(aim)
				var radius = 2.05 if move == "drop" else 1.6
				if move == "grab" and feet().distance_to(aim) < radius and ball.global_position.y < aim.y + 1.55 and ball.ghost <= 0.0:
					ball.held_by = self
					ball.mash = 0
					ball.stuck = false
					notice.emit("mash to wriggle out")
				elif move == "grab":
					recover()
				else:
					disk(aim, radius, 1.58, 20 if move == "drop" else 16)
			elif move == "grab" and beat == 1 and t >= 2.6 and ball.held_by == self:
				release_grab()
				ball.hurt(24, center)
		"flick":
			if beat == 0 and t >= 0.56:
				beat = 1
				flick()
		"drum":
			if beat < 3 and t >= 0.1 + beat * 0.45:
				beat += 1
				impact(center, 1.4 - beat * 0.15)
				spawn(WAVE, center + Vector3.UP * 0.04).start(ball, 12, 9.0, 10.0)
				if ball.global_position.y <= center.y + 0.71 and ball.vel.y < 2.0:
					ball.vel.y = 6.2

func flick():
	var at = middle() + Vector3.UP * 0.35
	shot("chunk", at, at.direction_to(ball.global_position) * 9.2, 14, 26)

func middle():
	return global_position + Vector3(0.16 if not pic.flip_h else -0.16, tall, 0)

func weakness():
	return super() and opened and hits < (3 if move == "eye" else 2)

func recover_pose():
	thumb.hide()
	opened = true
	pose("idle")
	if move in ["slap", "drop"]:
		pic.pause()
		pic.frame = pic.sprite_frames.get_frame_count("idle") - 1
	flash()

func took_hit():
	if not weakness():
		opened = false
		pose("hurt")

func grip():
	return global_position + Vector3.UP * 1.4

func release_grab():
	if is_instance_valid(ball) and ball.held_by == self:
		ball.held_by = null
		ball.mash = 0

func let_me_go():
	release_grab()
	recover()

func change_phase():
	release_grab()
	thumb.hide()
	Snd.play("window", 0.7)
	notice.emit("smths coming round behind u")

func finish_pose():
	release_grab()
	thumb.hide()
	pose("hurt")
