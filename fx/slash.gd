extends AnimatedSprite3D

func start(dir, n):
	var cam = get_viewport().get_camera_3d()
	var x = cam.global_basis.x.dot(dir)
	flip_h = x < 0
	flip_v = n % 2 == 0
	play("go")
