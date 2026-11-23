extends Node3D

# comes out of the wall as you go past. misses, only just

func reach():
	show()
	Snd.play("grab", 0.6)
	$anim.play("reach")
