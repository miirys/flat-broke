extends Control

var slide
@onready var rim = $Rim

func _ready():
	resized.connect(center_rim)
	center_rim()

func center_rim():
	rim.pivot_offset = size * 0.5
	$Rim/Mark.position = Vector2(-16, size.y * 0.5)

func follow(rect, missing, move):
	var already = visible
	show()
	$Rim/Mark.modulate.a = 0.35 if missing else 1.0
	if slide:
		slide.kill()
	if already and move:
		slide = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		slide.tween_property(self, "position", rect.position, 0.19)
		slide.tween_property(self, "size", rect.size, 0.19)
		slide.tween_property($Rim/Mark, "position", Vector2(-16, rect.size.y * 0.5), 0.19)
	else:
		position = rect.position
		size = rect.size
		center_rim()

func press(which, move):
	if move:
		$Motion.play(which)
	else:
		$Motion.stop()
		rim.scale = Vector2.ONE
