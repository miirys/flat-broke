extends CharacterBody3D
class_name Bones

@export var title = "skeleton"
@export var level = 2
@export var hp = 40
@export var speed = 2.4
@export var reach = 2.1
@export var dmg = 12
@export var girth = 0.5
@export var tall = 1.0
@export var sight = 9.0
@export var windup = 0.75
@export var swing = "1H_Melee_Attack_Chop"
@export var asleep = false
@export var right_hand: PackedScene
@export var left_hand: PackedScene

enum {SLEEP, WAKE, STAND, CHASE, WINDUP, SWING, REST, HURT, DEAD}

signal fell

var state = STAND
var t = 0.0
var full = 40
var ball
var home = Vector3.ZERO
var pushed = Vector3.ZERO
var open = false
var anim: AnimationPlayer
var step = 0.0
var flash = 0.0
var mats = []
var plate
var bar

@onready var model = $model

func _ready():
	add_to_group("foes")
	full = hp
	home = global_position
	ball = get_tree().get_first_node_in_group("helmet")
	anim = model.find_child("AnimationPlayer", true, false)
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for n in ["Idle", "Idle_Combat", "Walking_D_Skeletons", "Walking_A", "Running_A", "Blocking", "2H_Melee_Idle", "Sit_Floor_Idle"]:
		if anim.has_animation(n):
			anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	give(right_hand, "handslot.r")
	give(left_hand, "handslot.l")
	ink(model)
	plates()
	if asleep:
		go(SLEEP)
		play("Skeletons_Awaken_Floor", 0.0)
		anim.seek(0.0, true)
	else:
		play("Idle_Combat")

func give(what, bone):
	if not what:
		return
	var sk = model.find_child("Skeleton3D", true, false)
	var a = BoneAttachment3D.new()
	a.bone_name = bone if sk.find_bone(bone) >= 0 else bone.replace(".", "_")
	sk.add_child(a)
	a.add_child(what.instantiate())

# own copy of the materials so only this one flashes
func ink(n):
	for m in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var a = m.get_active_material(i).duplicate()
			a.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			a.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			a.next_pass = load("res://art/outline.tres")
			m.set_surface_override_material(i, a)
			mats.append(a)

func plates():
	plate = Label3D.new()
	plate.font = load("res://fonts/pixel.ttf")
	plate.font_size = 16
	plate.outline_size = 8
	plate.pixel_size = 0.016
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.text = "lv%d %s" % [level, title]
	plate.modulate = Color("ffd9c2")
	plate.outline_modulate = Color("1b1020")
	plate.position.y = tall * 2.0 + 0.75
	add_child(plate)
	bar = MeshInstance3D.new()
	bar.mesh = QuadMesh.new()
	bar.mesh.size = Vector2(1.3, 0.14)
	bar.material_override = ShaderMaterial.new()
	bar.material_override.shader = load("res://art/hpbar.gdshader")
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.position.y = tall * 2.0 + 0.5
	add_child(bar)

func play(n, blend = 0.12, rate = 1.0):
	if anim.has_animation(n):
		anim.play(n, blend, rate)

func go(s):
	state = s
	t = 0.0

func middle():
	return global_position + Vector3.UP * tall

func can_hit():
	return state != DEAD and state != SLEEP and visible

func open_now():
	return open

func to_ball():
	var d = ball.global_position - global_position
	d.y = 0
	return d

func turn(d, dt, rate = 9.0):
	if d.length() < 0.05:
		return
	var a = atan2(d.x, d.z)
	if Dim.flat:
		a = 1.15 * sign(d.x)
	model.rotation.y = lerp_angle(model.rotation.y, a, 1.0 - exp(-rate * dt))

func _physics_process(dt):
	t += dt
	if state != DEAD and global_position.y < get_parent().dead_below:
		global_position = home
		velocity = Vector3.ZERO
		pushed = Vector3.ZERO
		reset_physics_interpolation()
		return
	var v = Vector3.ZERO
	match state:
		SLEEP:
			if to_ball().length() < sight and abs(ball.global_position.y - global_position.y) < 4.0:
				go(WAKE)
				play("Skeletons_Awaken_Floor", 0.0, 1.4)
				Snd.play("bones", 0.8, -4.0)
		WAKE:
			if not anim.is_playing():
				go(CHASE)
		DEAD:
			pass
		HURT:
			if t > 0.45:
				go(CHASE)
		_:
			v = think(dt)
	pushed = pushed.lerp(Vector3.ZERO, min(1.0, 5 * dt))
	velocity.x = v.x + pushed.x
	velocity.z = v.z + pushed.z
	velocity.y = velocity.y - 24.0 * dt
	if Dim.flat:
		velocity.z = (Dim.lane - global_position.z) * 6.0
	move_and_slide()

func ready_to_fight():
	return to_ball().length() < sight and not ball.frozen

func think(dt):
	var d = to_ball()
	match state:
		STAND:
			play("Idle_Combat")
			if ready_to_fight():
				go(CHASE)
		CHASE:
			turn(d, dt)
			if ball.frozen:
				play("Idle_Combat")
				return Vector3.ZERO
			if d.length() < reach * 0.85:
				go(WINDUP)
				open = false
				play(swing, 0.1, 0.55 / windup)
			elif d.length() < sight * 1.6:
				play("Walking_D_Skeletons", 0.2, speed * 0.5)
				return d.normalized() * speed
			else:
				play("Idle_Combat")
		WINDUP:
			turn(d, dt, 4.0)
			# last bit is when you can send it back
			if t > windup - 0.32 and not open:
				open = true
				flash = 1.0
				Snd.play("alert", 1.0, -8.0)
				Fx.number(middle() + Vector3.UP * tall, "!", Color("ffe45c"), 1.6)
			if t > windup:
				open = false
				go(SWING)
				land_it()
		SWING:
			if t > 0.35:
				go(REST)
		REST:
			if t > 0.7:
				go(CHASE)
	return Vector3.ZERO

func land_it():
	Snd.play("lunge", 0.7, -8.0)
	if to_ball().length() < reach + 0.4 and abs(ball.global_position.y - middle().y) < tall + 0.8 and ball.can_see(middle()):
		ball.hurt(dmg, global_position)

# the helmet calls this when it connects, says how it went
func take(who):
	if open:
		open = false
		lose(who, 34 + who.combo * 2, true)
		Snd.play("parry")
		return "parry"
	lose(who, 11 + who.combo * 2 + randi() % 5, false)
	Snd.play("hit", randf_range(0.95, 1.1) + who.combo * 0.04)
	return "hit"

func shocked(who):
	lose(who, 9 + randi() % 4, false)

func lose(who, n, big):
	if state == DEAD:
		return
	hp -= n
	flash = 1.0
	Fx.number(middle() + Vector3.UP * tall * 0.6, n, Color("ffe45c") if big else Color.WHITE, 1.5 if big else 1.0)
	var away = (global_position - who.global_position) * Vector3(1, 0, 1)
	pushed = away.normalized() * (9.0 if big else 5.0)
	if hp <= 0:
		die()
	elif big or state != WINDUP:
		go(HURT)
		open = false
		play("Hit_A", 0.05, 1.3)

func die():
	go(DEAD)
	open = false
	remove_from_group("foes")
	collision_layer = 0
	plate.hide()
	bar.hide()
	play("Death_C_Skeletons", 0.05, 1.2)
	Snd.play("bones")
	Fx.bits(middle(), Color("e6dcc4"), 14, 6.0)
	fell.emit()
	var w = create_tween()
	w.tween_interval(1.8)
	w.tween_property(model, "position:y", -1.2, 0.6)
	w.tween_callback(queue_free)

func _process(dt):
	# drawn on tens when its flat
	step += dt
	var tick = lerp(0.0, 0.1, Dim.k)
	if step >= tick:
		anim.advance(step)
		step = 0.0
	flash = max(0.0, flash - dt * 6.0)
	for m in mats:
		m.emission_enabled = flash > 0.01 or open
		m.emission = Color(1, 0.95, 0.8) if not open else Color(1, 0.5, 0.1)
		m.emission_energy_multiplier = max(flash * 0.9, 0.35 if open else 0.0)
	var near = global_position.distance_to(ball.global_position) < 13.0 and can_hit()
	plate.visible = near and Dim.k > 0.5
	bar.visible = near and (hp < full or Dim.k > 0.5)
	bar.set_instance_shader_parameter("left", clamp(float(hp) / full, 0.0, 1.0))
