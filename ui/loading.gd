extends CanvasLayer

# same as place() in shell.html
@export var margin = 40.0
@export var word_size = 22.0

@onready var corner = $Sheet/Corner
@onready var spot = $Sheet/Corner/Spot
@onready var word = $Sheet/Corner/Word

func _ready():
	get_viewport().size_changed.connect(place)
	place()

func start(still):
	show()
	$Fade.stop()
	$Sheet.modulate = Color.WHITE
	place()
	$Hop.play("still" if still else "hop")

func place():
	var win = Vector2(get_window().size)
	if win.x < 1 or win.y < 1:
		return
	var fit = min(win.x / 1280.0, win.y / 720.0)
	var px = max(1, round(fit * 1.25))
	var m = round(margin * fit)
	corner.scale = Vector2.ONE / fit
	spot.position = Vector2(win.x - m - 56 * px, win.y - m - 56 * px)
	spot.scale = Vector2(px, px)
	var size = round(word_size * fit)
	word.add_theme_font_size_override("font_size", size)
	var font = word.get_theme_font("font")
	word.position.x = spot.position.x + 2 * px - font.get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	word.position.y = round(spot.position.y + 55 * px - font.get_ascent(size))

func done(_still):
	if OS.has_feature("web") and JavaScriptBridge.eval("window.loaded ? loaded() : false", true):
		$Hop.stop()
		hide()
		return
	$Fade.play("out")
	await $Fade.animation_finished
	$Hop.stop()
	hide()
