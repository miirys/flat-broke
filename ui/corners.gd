extends Control

var slide
@onready var rim = $Rim

func _ready():
	resized.connect(center_rim)
	center_rim()

func center_rim():
	rim.pivot_offset = size * 0.5

func follow(rect, missing, move):
	var already = visible
	show()
	rim.get_node("BottomRight").visible = not missing
	if slide:
		slide.kill()
	if already and move:
		slide = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		slide.tween_property(self, "position", rect.position, 0.19)
		slide.tween_property(self, "size", rect.size, 0.19)
	else:
		position = rect.position
		size = rect.size

func press(which, move):
	if move:
		$Motion.play(which)
	else:
		$Motion.stop()
		rim.scale = Vector2.ONE
