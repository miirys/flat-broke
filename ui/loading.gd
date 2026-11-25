extends CanvasLayer

const BILLS = ["paying for the floor", "paying for the walls", "trying to afford depth", "one lamp paid for"]

func pay(amount):
	var stage = mini(int(amount * BILLS.size()), BILLS.size() - 1)
	$Sheet/Page/Bill.text = BILLS[stage]
	$Sheet/Page/Percent.text = "%d%%" % roundi(amount * 100.0)
	for i in 12:
		$Sheet/Page.get_node("Coin%d" % i).modulate = Color.WHITE if i < int(amount * 12.0) else Color("544969")

func done(still):
	pay(1.0)
	if not still:
		$Motion.play("leave")
		await $Motion.animation_finished
	hide()
