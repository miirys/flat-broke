extends CanvasLayer

func pay(amount):
	$Sheet/Page/Percent.text = "%d%%" % roundi(amount * 100.0)

func done(_still):
	pay(1.0)
	$Hop.stop()
	hide()
