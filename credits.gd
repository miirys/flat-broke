extends Control

# secs credits.ogg rings on after its last chord
const TAIL = 10.45
const HOLD = 2.5

const FONT = preload("res://fonts/pixel_ui.tres")
const INK = Color("e0d3ad")
const DIM = Color("86715f")
const SKETCH_ARTIST = "@mystikdraws for art custom sketches and designs"
const SKETCHES = [
	["hanne", preload("res://ui/sketches/hanne.png")],
	["you", preload("res://ui/sketches/helmet.png")],
	["rimmy", preload("res://ui/sketches/rimmy.png")],
	["the auditor", preload("res://ui/sketches/auditor.png")],
	["the giant", preload("res://ui/sketches/giant.png")],
]

# heading, then the lines under it
const ROLL = [
	["made by", "miirys"],
	["original music", "a dawn of life", "~the painting hall", "the morning we stayed out", "~the way out", "under my sleeve", "~these credits"],
	["more music from opengameart.org", "cave theme by brandon75689", "spooky dungeon by memoraphile",
		"sylvan waltz by otto halmen", "spooky waltz by aureolus_omicron", "skeleton waltz theme by wolfgang_",
		"boss fight and epic boss battle by juhani junkala", "jrpg piano by joth",
		"~licensed cc0, cc-by 3.0 n cc-by 4.0"],
	["fonts", "pixelify sans by stefie justprince", "press start 2p by codeman38", "m plus rounded 1c"],
	["death sound", "miirys (me :3)"],
	["special thanks", SKETCH_ARTIST, "@gapk._ HUGE HELP with the original soundtracks <3"],
	["", "~made in godot 4.7"],
]

@onready var list = $list

func _ready():
	line("THANKS TO ALL OF YOU THAT PLAYED <3", 30, INK)
	gap(220)
	for part in ROLL:
		if part[0]:
			line(part[0], 18, DIM)
			gap(6)
		for s in part.slice(1):
			# ~ is the small dim note
			if s.begins_with("~"):
				line(s.substr(1), 18, DIM)
			else:
				line(s, 24, INK)
			if s == SKETCH_ARTIST:
				gap(12)
				sketch_row()
				gap(6)
				line("(all of these sketches were done by him!)", 18, DIM)
				gap(18)
		if part != ROLL[-1]:
			gap(72)

func line(text, size, color, parent: Container = null):
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.custom_minimum_size.y = roundf(size * 1.45)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	(parent if parent else list).add_child(l)

func sketch_row():
	var row = HBoxContainer.new()
	row.name = "sketches"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	list.add_child(row)

	var edge = StyleBoxFlat.new()
	edge.bg_color = Color("c7bba2")
	edge.content_margin_right = 2
	edge.content_margin_bottom = 2
	for sketch in SKETCHES:
		var card = VBoxContainer.new()
		card.add_theme_constant_override("separation", 4)
		row.add_child(card)
		var paper = PanelContainer.new()
		paper.add_theme_stylebox_override("panel", edge)
		card.add_child(paper)
		var photo = TextureRect.new()
		photo.texture = sketch[1]
		photo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var aspect = float(photo.texture.get_width()) / photo.texture.get_height()
		photo.custom_minimum_size = Vector2(roundf(aspect * 210), 210)
		paper.add_child(photo)
		line(sketch[0], 18, DIM, card)

func gap(h):
	var c = Control.new()
	c.custom_minimum_size.y = h
	list.add_child(c)

func roll():
	show()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Snd.music("credits", 0.1)
	var song = Snd.tunes["credits"]
	song.stream.loop = false
	var last = maxf(song.stream.get_length() - TAIL, 5.0)
	var top = size.y
	var dist = top + list.size.y
	var latency = AudioServer.get_output_latency()
	list.position.y = top
	var t = 0.0
	while t < last and song.playing:
		await get_tree().process_frame
		var audible = song.get_playback_position() + AudioServer.get_time_since_last_mix() - latency
		t = maxf(t, audible)
		list.position.y = ceilf(top - minf(t / last, 1.0) * dist)
	while song.playing:
		await get_tree().process_frame
	await get_tree().create_timer(HOLD).timeout
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
