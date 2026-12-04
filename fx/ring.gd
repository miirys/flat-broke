extends AnimatedSprite3D

func start(color, big):
	if big > 3.5:
		scale = Vector3.ONE * 2
	var n = "rust"
	if color.b > color.r:
		n = "blue"
	elif color.g > 0.6:
		n = "amber"
	# side view gets the plain flat ring, the dust is too much there
	if Dim.flat:
		n += "_flat"
	play(n)
