extends AnimatedSprite3D
class_name Pic

# pixel person standing about in the 3d world. turns to the camera, leans, squashes

@export var feet = 2.0

var lean = 0.0
var squish = Vector2.ONE
var hit = 0.0
var tint = Color.WHITE

func _process(dt):
	var cam = get_viewport().get_camera_3d()
	if cam:
		var up = cam.global_rotation
		# stands up unless youre looking straight down at him
		if up.x > -0.9:
			up.x = 0.0
		global_rotation = Vector3(up.x, up.y, 0)
		rotate_object_local(Vector3.BACK, lean)
		scale = Vector3(squish.x, squish.y, 1)
	hit = move_toward(hit, 0.0, dt * 5)
	modulate = tint.lerp(Color(5, 5, 5), hit)

func go(n):
	if animation != n:
		play(n)

func again(n):
	# not everyone has every move drawn
	if not sprite_frames.has_animation(n):
		hit = 1.0
		return
	stop()
	play(n)
