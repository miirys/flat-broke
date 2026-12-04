extends Node

var bank = {}
var voices = []
var next = 0
var mouths = []
var said = 0
var tunes = {}
var now = ""
var quiet = false
var moved = 0

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	for f in DirAccess.get_files_at("res://sound"):
		var n = f.replace(".import", "").replace(".remap", "")
		if n.ends_with(".ogg") or n.ends_with(".wav"):
			bank[n.get_basename()] = load("res://sound/" + n)
	for i in 14:
		var p = AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		voices.append(p)
	for i in 3:
		var p = AudioStreamPlayer.new()
		p.bus = "Voices"
		add_child(p)
		mouths.append(p)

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

func move():
	if Time.get_ticks_msec() - moved < 90:
		return
	moved = Time.get_ticks_msec()
	play("move", randf_range(0.96, 1.04), -3.0)

func blip(who):
	var n = "blip_" + who
	var pitch = randf_range(0.94, 1.06)
	if who == "auditor":
		n = "blip_sys"
		pitch = 0.72
	elif not bank.has(n):
		n = "blip_you"
	if quiet:
		return
	var p = mouths[said]
	said = (said + 1) % mouths.size()
	p.stream = bank[n]
	p.pitch_scale = pitch
	p.volume_db = -12.0
	p.play()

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
		p.bus = "Music"
		# web decodes the whole song first otherwise
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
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
