extends Node

var bank = {}
var voices = []
var next = 0
var tunes = {}
var now = ""
var quiet = false

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for f in DirAccess.get_files_at("res://sound"):
		var n = f.replace(".import", "").replace(".remap", "")
		if n.ends_with(".ogg") or n.ends_with(".wav"):
			bank[n.get_basename()] = load("res://sound/" + n)
	for i in 14:
		var p = AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)

func play(n, pitch = 1.0, db = 0.0):
	var stream = bank[n]
	if quiet:
		return
	var p = voices[next]
	next = (next + 1) % voices.size()
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = db - 5.0
	p.play()

func blip(who):
	var n = "blip_" + who
	if not bank.has(n):
		n = "blip_you"
	play(n, randf_range(0.94, 1.06), -7.0)

# both boss tracks run together so i can swap between them
func music(n, fade = 1.2):
	if n == now:
		return
	if tunes.has(now):
		hush(tunes[now], fade)
	now = n
	if n == "":
		return
	if not tunes.has(n):
		var p = AudioStreamPlayer.new()
		p.stream = load("res://music/%s.ogg" % n)
		p.stream.loop = true
		add_child(p)
		tunes[n] = p
	var p = tunes[n]
	if not p.playing:
		p.volume_db = -50
		p.play()
	var t = create_tween()
	t.tween_property(p, "volume_db", -9.0, fade).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	p.set_meta("t", t)

func hush(p, fade):
	if p.has_meta("t"):
		p.get_meta("t").kill()
	var t = create_tween()
	t.tween_property(p, "volume_db", -50.0, fade)
	t.tween_callback(p.stop)
	p.set_meta("t", t)

func cut():
	for p in tunes.values():
		if p.has_meta("t"):
			p.get_meta("t").kill()
		p.stop()
	now = ""
