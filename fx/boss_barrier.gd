extends Node3D

var ball
var speed = Vector3.ZERO
var life = 0.0
var damage = 0
var spent = false

func start(helmet, box, v, secs, n, paper):
	ball = helmet
	$paper.visible = paper
	$rope.visible = not paper
	$paper.scale = box
	$rope.scale = box
	speed = v
	life = secs
	damage = n

func _physics_process(dt):
	if is_queued_for_deletion() or ball.frozen:
		return
	global_position += speed * dt
	life -= dt
	var d = (ball.global_position - global_position).abs()
	var size = $paper.scale * 0.5 + Vector3.ONE * ball.R
	if not spent and d.x < size.x and d.y < size.y and d.z < size.z and ball.ghost <= 0.0:
		spent = true
		ball.hurt(damage, global_position)
	if life <= 0.0:
		queue_free()
