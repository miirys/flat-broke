extends Node3D

var ball
var damage = 0
var radius = 0.6
var size = 9.0
var speed = 10.0
var hit = false

func start(helmet, n, far, fast):
	ball = helmet
	damage = n
	size = far
	speed = fast

func _physics_process(dt):
	if is_queued_for_deletion() or ball.frozen:
		return
	radius += speed * dt
	$ring.scale = Vector3(radius, 0.6, radius)
	var d = ball.global_position - global_position
	if not hit and absf(Vector2(d.x, d.z).length() - radius) < 0.55 and d.y < 0.8 and d.y > -0.25:
		ball.hurt(damage, global_position)
		hit = true
	if radius >= size:
		queue_free()
