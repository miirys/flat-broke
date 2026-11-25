extends Node2D

const REST = Vector2(360, 368)
const PIN = Vector2(592, -16)
const SLIME = Vector2(1020, 579)
const DOOR = Vector2(806, 418)

var aim = REST
var idle = 8.0
var age = 0.0
var watch = 0.0
var gel = "sleep"
var seen = false
var looks = -1
var fingers = false
var still = false

@onready var lamp = $Lamp
@onready var light = $Lamp/Light

func _ready():
	$Slime.animation_finished.connect(settle)

func steer(at):
	aim = at.clamp(Vector2(156, 86), Vector2(1120, 575))
	idle = 0.0

func park():
	idle = 8.0

func click(at):
	if gel == "hide" or lit(SLIME) < 0.45 or at.distance_to(SLIME) > 49:
		return false
	Snd.play("slop", 1.06, -2.0)
	gel = "blink"
	watch = 0.85
	$Slime.stop()
	if still:
		$Rimmy.frame = 24
	else:
		$Slime.play("purupuru")
	return true

func settle(which):
	if which == "purupuru":
		slime("blink")

func lit(at):
	return 1.0 - smoothstep(78.0, 251.0, lamp.position.distance_to(at))

func slime(state):
	gel = state
	if still:
		$Slime.stop()
		$Rimmy.position = SLIME
		$Rimmy.scale = Vector2(2, 2)
		$Rimmy.frame = 32 if state == "sleep" else 0
	else:
		$Slime.play(state)

func _process(dt):
	if not is_visible_in_tree():
		return
	age += dt
	idle += dt
	var at = REST if idle > 1.8 else aim
	if not still:
		at += Vector2(sin(age * 1.65) * 22.0, cos(age * 2.1) * 7.0)
		lamp.position = lamp.position.lerp(at, minf(4.6 * dt, 1.0))
	else:
		lamp.position = at
	$Cable.set_point_position(1, lamp.position)
	lamp.rotation = (lamp.position - PIN).angle() - PI / 2.0
	light.rotation = -lamp.rotation
	light.energy = 2.6 if still else 2.6 + 0.1 * sin(age * 7.1)
	$Eyes.modulate.a = 1.0 if lit(DOOR) < 0.05 else 0.0
	var picture = lit($Hanne.position)
	if picture > 0.45 and not seen:
		seen = true
		looks = (looks + 1) % 3
		$Hanne.frame = looks
	elif picture < 0.14:
		seen = false
	$Hanne.modulate.a = picture
	var hand_light = lit(Vector2(626, 113))
	if not fingers:
		$Hand.modulate.a = hand_light
		if hand_light > 0.66:
			fingers = true
			if still:
				$Hand.hide()
			else:
				$Fingers.play("hand")
	var on = lit(SLIME)
	if $Slime.current_animation == "purupuru":
		$Rimmy.modulate.a = on
		return
	if gel == "hide":
		if still:
			$Rimmy.modulate.a = 0.0
		if on < 0.1:
			watch = 0.0
			$Rimmy.position = SLIME
			$Rimmy.scale = Vector2(2, 2)
			slime("sleep")
		return
	$Rimmy.modulate.a = on
	watch = watch + dt if on > 0.52 else maxf(0.0, watch - 2.0 * dt)
	if watch > 3.5:
		slime("hide")
	elif watch > 0.75 and gel == "sleep":
		slime("blink")
	elif watch <= 0.0 and gel != "sleep":
		slime("sleep")
