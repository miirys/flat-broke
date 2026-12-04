extends Node3D

var side = false
var kind = ""
var long = 0.0
var dug = false

func lane(from, to, wide, what):
	kind = what
	side = Dim.flat
	var d = to - from
	d.y = 0
	long = maxf(d.length(), 0.2)
	rotation.y = atan2(-d.z, d.x)
	$rut.position.x = long / 2
	$start.position.x = -wide / 2
	$tip.position.x = long + wide / 2
	var drawn = 1.15 if what == "rush" else 1.3
	var tail = "_side" if side else ""
	$start.animation = what + "_start" + tail
	$tip.animation = what + "_end" + tail
	for p in [$rut, $start, $tip]:
		p.show()
		if side:
			stand(p)
			p.flip_h = d.x < 0
		else:
			p.scale.z = wide / drawn
	show_pose(0)

func ring(size, what):
	kind = what
	side = Dim.flat
	var drawn = 2.65 if what == "leap" else 3.15
	$spot.animation = what + ("_side" if side else "")
	$spot.scale = Vector3.ONE * size / drawn
	$spot.show()
	if side:
		stand($spot)
	show_pose(0)

func stand(p):
	p.axis = Vector3.AXIS_Z
	p.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	p.offset.y = 8

func dig():
	if not dug:
		dug = true
		show_pose(1)

func split():
	ring(2.65, "leap")
	show_pose(2)
	get_tree().create_timer(1.2, false).timeout.connect(queue_free)

func show_pose(n):
	if kind == "leap" or kind == "spin":
		$spot.frame = n
		return
	$start.frame = n
	$tip.frame = n
	# rows in pike_rut.png
	var y = 0
	var h = 56
	if side:
		y = 236
		h = 20
	elif kind == "chop":
		y = 112
		h = 62
	$rut.region_rect = Rect2(0, y + h * n, mini(int(long / $rut.pixel_size), 230), h)
