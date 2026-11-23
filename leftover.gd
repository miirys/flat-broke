extends Bones

# gets back up once unless you land on the pile

var ups = 1
var pile = false

func shocked(who):
	if pile:
		stomped()
	else:
		super(who)

func stomped():
	ups = 0
	hp = 0
	pile = false
	Fx.star(global_position, 2.0)
	Fx.bits(global_position, Color("e0d3ad"), 14, 6.0)
	Snd.play("bones", 1.3)
	fell.emit()
	queue_free()

func can_hit():
	return super() and not pile

func die():
	if ups <= 0:
		super()
		return
	ups -= 1
	pile = true
	go(DEAD)
	open = false
	pic.again("die")
	Snd.play("bones")
	await get_tree().create_timer(2.6, false).timeout
	if not pile:
		return
	pic.again("wake")
	Snd.play("bones", 0.7)
	await get_tree().create_timer(0.8, false).timeout
	if not pile:
		return
	pile = false
	hp = int(full * 0.6)
	go(CHASE)

func _physics_process(dt):
	super(dt)
	# diving on the pile counts even if it isnt a target
	if pile and ball.diving and ball.global_position.distance_to(global_position) < 1.6:
		stomped()
