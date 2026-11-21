extends Bones

# shield up unless hes swinging. from above or on the flash works

func take(who):
	var above = who.global_position.y > middle().y + tall * 0.7
	if not open and not above and state in [STAND, CHASE, WINDUP]:
		Snd.play("clang")
		Fx.number(middle(), "block", Color("aab4c8"))
		if state != WINDUP:
			play("Block_Hit", 0.05)
		return "block"
	return super(who)
