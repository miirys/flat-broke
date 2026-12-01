extends Node3D

func reach():
	show()
	Snd.play("grab", 0.6)
	$anim.play("reach")
