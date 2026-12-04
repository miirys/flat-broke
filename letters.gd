extends Control

signal spoke(on)
signal slammed
signal accent(tag)

const FONT = preload("res://fonts/PixelifySans-Medium.ttf")
const TAGS = ["shake", "wave", "jelly", "slurp", "big", "small", "glitch", "gold", "red", "cold", "slam", "i", "pink", "slime"]
const PAPER = Color("f4ebdf")
const BLUE = Color("36a9ee")
const ICE = Color("7fd4ff")
const RED = Color("ef8f8f")

var pages = []
var glyphs = []
var shown = 0
var clock = 0.0
var wait = 0.0
var reduce = false
var animated = false
var skipped = 0.0
var settle = 0.0
var paper = PAPER

func put(words):
	pages.clear()
	var tokens = read_tags(words)
	var line_h = 40 if Set.big_text else 35
	var top = 31 if Set.big_text else 29
	var page = []
	var x = 0.0
	var row = 0
	var i = 0
	while i < tokens.size():
		var g = tokens[i]
		if g.c == "\n":
			x = 0.0
			row += 1
			i += 1
			continue
		var end = i + 1
		var width = g.w
		if g.c != " " and (i == 0 or tokens[i - 1].c in [" ", "\n"] or x == 0.0):
			while end < tokens.size() and tokens[end].c not in [" ", "\n"]:
				width += tokens[end].w
				end += 1
		if g.c == " " and x == 0.0:
			i += 1
			continue
		if x > 0.0 and (x + g.w > size.x or (width <= size.x and x + width > size.x)):
			row += 1
			x = 0.0
			if g.c == " ":
				i += 1
				continue
		if row >= 3:
			pages.append(page)
			page = []
			row = 0
		g.at = Vector2(roundf(x), top + row * line_h)
		page.append(g)
		x += g.w
		i += 1
	if not page.is_empty() or pages.is_empty():
		pages.append(page)

func read_tags(words):
	var tokens = []
	var tags = []
	var i = 0
	while i < words.length():
		if words[i] == "[":
			var end = words.find("]", i + 1)
			if end >= 0:
				var tag = words.substr(i + 1, end - i - 1)
				if tag.begins_with("p=") and tag.substr(2).is_valid_float():
					tokens.append({"c": "", "w": 0.0, "pause": clampf(tag.substr(2).to_float(), 0.0, 10.0)})
					i = end + 1
					continue
				var name = tag.trim_prefix("/")
				if name in TAGS:
					if tag.begins_with("/"):
						var last = tags.rfind(name)
						if last >= 0:
							tags.remove_at(last)
					else:
						tags.append(name)
					i = end + 1
					continue
		var c = words[i]
		var px = 36 if "big" in tags else 21 if "small" in tags else 28
		if Set.big_text:
			px = roundi(px * 1.2)
		var width = FONT.get_char_size(c.unicode_at(0), px).x
		tokens.append({"c": c, "tags": tags.duplicate(), "px": px, "w": width, "born": -1.0})
		i += 1
	return tokens

func show_page(index):
	clock = 0.0
	shown = 0
	wait = 0.0
	animated = false
	settle = 0.0
	glyphs = pages[index]
	queue_redraw()

func done():
	return shown >= glyphs.size() and wait <= 0.0

func finish():
	for i in range(shown, glyphs.size()):
		var g = glyphs[i]
		if g.has("tags"):
			check_motion(g.tags)
			feel(i)
	skipped = clock
	shown = glyphs.size()
	wait = 0.0
	spoke.emit(false)
	queue_redraw()

func check_motion(tags):
	for tag in ["wave", "shake", "jelly", "slurp", "glitch", "cold", "slime"]:
		if tag in tags:
			animated = true
	if "slam" in tags or "big" in tags:
		settle = clock + 0.24

func feel(index):
	var tags = glyphs[index].tags
	var prev = glyphs[index - 1].get("tags", []) if index > 0 else []
	for tag in ["slam", "cold", "shake"]:
		if tag in tags and tag not in prev:
			accent.emit(tag)
			if tag == "slam":
				slammed.emit()

func tick(dt, speed, still):
	var redraw = reduce != still
	var before = shown
	reduce = still
	clock += dt
	if wait > 0.0 or shown < glyphs.size():
		wait -= dt * speed
		while wait <= 0.0 and shown < glyphs.size():
			var g = glyphs[shown]
			shown += 1
			if g.c.is_empty():
				wait += g.pause
				spoke.emit(false)
				continue
			g.born = clock
			check_motion(g.tags)
			wait += 0.03
			var voice = g.c not in " \t.,!?…:;"
			spoke.emit(voice)
			if g.c in ".,!?…":
				wait += 0.085 if g.c == "," else 0.16
			if shown < glyphs.size() and glyphs[shown].at.y > g.at.y:
				wait += 0.07
			if "cold" in g.tags:
				wait += 0.03
			feel(shown - 1)
	if redraw or before != shown or (not reduce and (animated or clock - dt < settle)):
		queue_redraw()

func _draw():
	for i in shown:
		var g = glyphs[i]
		if g.c in [" ", ""]:
			continue
		var tags = g.tags
		var at = g.at
		var tint = paper
		var letter = g.c
		var age = maxf(0.0, clock - g.born) if g.born >= 0.0 else 1.0
		var stretch = Vector2.ONE
		var skew = 0.0
		if "gold" in tags:
			tint = Color("fff2b8")
		if "red" in tags:
			tint = RED
		if "pink" in tags:
			tint = Color("f5a8c8")
		if "slime" in tags:
			tint = ICE
		var tall = g.px * 0.7
		if "jelly" in tags:
			tint = BLUE.lerp(ICE, 0.55)
			if not reduce:
				var squash = exp(-age * 6.0) * sin(age * 26.0) * 0.3
				var u = fposmod(clock * 1.4 - i * 0.11, 1.0)
				if u < 0.25:
					at.y -= roundf(sin(u / 0.25 * PI) * g.px * 0.05)
					squash -= sin(u / 0.25 * PI) * 0.08
				elif u < 0.4:
					squash += (1.0 - (u - 0.25) / 0.15) * 0.16
				elif u > 0.9:
					squash += (u - 0.9) / 0.1 * 0.08
				var dy = roundf(squash * tall)
				stretch = Vector2(1.0 + roundf(dy / tall * 0.8 * g.w) / maxf(g.w, 1.0), 1.0 - dy / tall)
		if "slurp" in tags:
			tint = BLUE.lerp(ICE, 0.55)
			var last = i
			while last + 1 < glyphs.size() and "slurp" in glyphs[last + 1].get("tags", []):
				last += 1
			var since = clock - glyphs[last].born if glyphs[last].born >= 0.0 else clock - skipped
			if not reduce and letter in "rR" and last < shown and since > 0.14 and fposmod(since - 0.14, 2.6) < 0.16:
				at.y += roundf(g.px / 9.0)
		if "i" in tags:
			skew = 0.22
		if "cold" in tags:
			tint = ICE
		if not reduce:
			if "shake" in tags or "cold" in tags:
				at.x += (int(clock * 48.0) + i * 3) % 3 - 1
			if "shake" in tags:
				at.y += (int(clock * 35.0) + i * 2) % 5 - 2
			if "wave" in tags:
				at.y += roundf(sin(clock * 7.0 + i * 0.45) * 4.0)
			if "slime" in tags:
				at.y += roundf(sin(clock * 2.6 + i * 0.8) * 1.4)
			if "cold" in tags:
				tint.a = lerpf(0.35, 1.0, minf(age * 4.0, 1.0))
				if age < 0.25:
					draw_rect(Rect2(at.x + g.w - 2, at.y - 22, 2, 2), ICE)
					draw_rect(Rect2(at.x - 2, at.y - 7, 2, 2), tint)
			if "big" in tags:
				if age < 0.09:
					stretch *= lerpf(0.7, 1.17, age / 0.09)
				else:
					stretch *= lerpf(1.17, 1.0, minf((age - 0.09) / 0.13, 1.0))
			if "slam" in tags:
				at.y -= roundf(14.0 * maxf(0.0, 1.0 - age * 11.0))
			if "glitch" in tags and (int(clock * 18.0) + i) % 13 < 2:
				letter = "#/%?01"[(int(clock * 26.0) + i) % 6]
				draw_char(FONT, at + Vector2(-2, 0), letter, g.px, BLUE)
				draw_char(FONT, at + Vector2(2, 0), letter, g.px, RED)
				tint.a = 0.88
		var mid = roundf(g.w * 0.5)
		draw_set_transform_matrix(Transform2D(Vector2(stretch.x, 0), Vector2(-skew, stretch.y), at + Vector2(mid, 0)))
		draw_char(FONT, Vector2(-mid, 0), letter, g.px, tint)
		draw_set_transform_matrix(Transform2D.IDENTITY)
