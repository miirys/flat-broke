extends Node2D

const SLIME = Vector2(1020, 579)

var idle = 0.0
var awake = 0.0
var flicker = 6.0
var fingers = false
var still = false

@onready var lamp = $Lamp

func steer(at):
	park()
	var dx = at.x - $Hanne.position.x
	if dx < -90:
		$Hanne.frame = 0
	elif dx > 90:
		$Hanne.frame = 2
	else:
		$Hanne.frame = 1

func park():
	idle = 0.0
	if fingers:
		fingers = false
		$Fingers.pause()
		create_tween().tween_property($Hand, "position:y", -75.0, 0.25)

func click(at):
	if at.distance_to(SLIME) > 49:
		return false
	park()
	Snd.play("slop", 1.06, -2.0)
	awake = 4.0
	$Slime.stop()
	if still:
		$Rimmy.frame = 24
	else:
		$Slime.play("purupuru")
	return true

func settle(which):
	if which == "purupuru":
		$Slime.play("blink")

func lit(at):
	return 1.0 - smoothstep(78.0, 251.0, lamp.position.distance_to(at))

func _process(dt):
	if not is_visible_in_tree():
		return
	idle += dt
	flicker -= dt
	if flicker < 0.0:
		flicker = randf_range(5.0, 11.0)
		if not still:
			$Gutter.play("gutter")
	if awake > 0.0:
		awake -= dt
		if awake <= 0.0:
			$Slime.play("sleep")
	if idle > 20.0 and not fingers and not still:
		fingers = true
		$Fingers.play("hand")
