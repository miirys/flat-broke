extends Node3D

# follows you about. no collision, she just keeps up

var ball
var face = "ok"
var t = 0.0
var hop = 0.0
var follow = true
var aim = Vector3.ZERO
var look = 0.0
var saying = 0

@onready var skin = $skin
@onready var bubble = $bubble

func _ready():
	ball = get_tree().get_first_node_in_group("helmet")
	for m in skin.get_children():
		m.material_override = load("res://art/skin.tres") if m.name == "body" else load("res://art/face.tres")
	mood("ok")

func mood(m):
	face = m
	for q in skin.get_children():
		q.visible = q.name == "body" or q.name == "face_" + m

func middle():
	return global_position + Vector3.UP * 0.5

func _process(dt):
	t += dt
	if follow:
		keep_up()
	var to = (aim - global_position) * Vector3(1, 0, 1)
	var moving = to.length() > 0.5
	if moving:
		hop += dt * (7.5 if follow else 5.0)
		var pace = clamp(to.length() * 2.2, 1.5, 11.0) if follow else 1.5
		global_position += to.normalized() * min(pace * dt * max(0.1, sin(hop)) * 1.6, to.length())
		look = atan2(to.x, to.z)
	else:
		hop = 0.0
	if follow:
		global_position.y = lerp(global_position.y, aim.y, 1.0 - exp(-10.0 * dt))
	var a = look
	if Dim.flat:
		a = 0.75 * sign(sin(look) + 0.001)
	elif not moving:
		var d = ball.global_position - global_position
		a = atan2(d.x, d.z)
	skin.rotation.y = lerp_angle(skin.rotation.y, a, 1.0 - exp(-8.0 * dt))
	var wob = sin(hop) * 0.14 if moving else sin(t * 3.4) * 0.03
	if face == "scared":
		wob = sin(t * 30.0) * 0.06
	skin.position.y = max(0.0, sin(hop)) * 0.45
	skin.scale = Vector3(1.0 - wob, 1.0 + wob * 1.3, 1.0 - wob)

func keep_up():
	var off = Vector3(-1.9 * sign(ball.vel.x + 0.01), 0, 0)
	if not Dim.flat:
		off = Basis(Vector3.UP, ball.yaw) * Vector3(-1.3, 0, 0.6)
	aim = ball.blob.global_position + off
	if aim.distance_to(global_position) > 14.0:
		global_position = aim

func mutter(s):
	saying += 1
	var me = saying
	bubble.show()
	for i in s.length():
		if me != saying:
			return
		bubble.text = s.left(i + 1)
		if i % 3 == 0:
			Snd.blip("marl")
		await get_tree().create_timer(0.035, false).timeout
	await get_tree().create_timer(2.6, false).timeout
	if me == saying:
		bubble.hide()
