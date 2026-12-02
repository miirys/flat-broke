extends RigidBody3D

@export var tough = 8.0

func bonk(who, into, n):
	if into > tough or who.diving:
		Snd.play("bones", 0.7, -4.0)
		Fx.bits(global_position, Color("a9713c"), 14, 5.0)
		queue_free()
	elif into > 4.0:
		Snd.play("bones", 1.4, -12.0)
		Fx.bits(global_position, Color("a9713c"), 3, 2.0)

func _physics_process(_dt):
	if Dim.flat:
		linear_velocity.z = (Dim.lane - global_position.z) * 4.0
