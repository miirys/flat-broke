extends CanvasLayer

# keep these the same as place() in shell.html or the helmet jumps when godot takes over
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

# works in real screen pixels so the helmet stays crisp at any window size
func place():
	var win = Vector2(get_window().size)
	var fit = min(win.x / 1280.0, win.y / 720.0)
	var px = max(1, round(fit * 1.25))
	var m = round(margin * fit)
	corner.scale = Vector2.ONE / fit
	# helmet art stops at 56,56 inside its 64 frame
	spot.position = Vector2(win.x - m - 56 * px, win.y - m - 56 * px)
	spot.scale = Vector2(px, px)
	var size = round(word_size * fit)
	word.add_theme_font_size_override("font_size", size)
	var font = word.get_theme_font("font")
	word.position.x = spot.position.x + 2 * px - word.size.x
	word.position.y = round(spot.position.y + 55 * px - font.get_ascent(size))

func done(_still):
	# the page's own loader is still on top the first time, it fades itself out
	if OS.has_feature("web") and JavaScriptBridge.eval("window.loaded ? loaded() : false", true):
		$Hop.stop()
		hide()
		return
	$Fade.play("out")
	await $Fade.animation_finished
	$Hop.stop()
	hide()
