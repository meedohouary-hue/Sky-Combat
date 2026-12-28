extends Node3D
var main
var spec
var is_player = false
var is_ground = false
var hp = 100.0
var max_hp = 100.0
var speed = 0.0
var throttle = 0.7
var missiles = 0
var bombs = 0
var cool = 0.0

func setup(m, s, p, g):
	main = m
	spec = s
	is_player = p
	is_ground = g
	hp = s[3]
	max_hp = s[3]
	missiles = s[4]
	bombs = s[5]
	speed = s[1] * 0.7
	var c = Color(.4,.45,.5) if p else Color(.5,.2,.15)
	if g:
		add_child(main.box_mesh(Vector3(24, 12, 24), c))
		return
	for part in [[Vector3(2,2,15), Vector3.ZERO], [Vector3(13,.3,4), Vector3(0,0,1)],
			[Vector3(6,.3,2), Vector3(0,0,6.5)], [Vector3(.3,3,2.5), Vector3(0,2,6)]]:
		var n = main.box_mesh(part[0], c)
		n.position = part[1]
		add_child(n)

func damage(d):
	if hp <= 0:
		return
	hp -= d
	if hp <= 0:
		main.boom(position, 6.0)
		main.targets.erase(self)
		if not is_player:
			queue_free()
		else:
			visible = false

func _process(delta):
	if hp <= 0:
		return
	cool -= delta
	var foe = main.player
	if is_ground:
		if foe.hp > 0 and cool <= 0 and position.distance_to(foe.position) < 1800:
			cool = 9.0
			main.fire("missile", self, foe)
		return
	var pitch = 0.0
	var roll = 0.0
	if is_player:
		var stick = main.hud.stick
		if main.cfg.gyro:
			var g = Input.get_gravity()
			stick = Vector2(g.x, -g.z - 5.0) / 4.0
		stick = (stick * main.cfg.sens).limit_length(1.0)
		roll = -stick.x
		pitch = stick.y * (-1.0 if main.cfg.invert else 1.0)
		throttle = main.hud.throttle
		rotate_object_local(Vector3.RIGHT, pitch * spec[2] * delta)
		rotate_object_local(Vector3.BACK, roll * spec[2] * 1.6 * delta)
		rotate_y(global_basis.x.y * 0.6 * delta)
	else:
		var aim = foe.position
		if position.y < main.height(position.x, position.z) + 250:
			aim = position + Vector3(0, 500, -200)
		var want = global_transform.looking_at(aim, Vector3.UP).basis
		global_basis = Basis(global_basis.get_rotation_quaternion().slerp(want.get_rotation_quaternion(), 0.5 * delta))
		var to = foe.position - position
		if foe.hp > 0 and cool <= 0 and to.length() < 900 and (-global_basis.z).angle_to(to) < 0.3:
			cool = 6.0
			main.fire("missile", self, foe)
	var fwd = -global_basis.z
	var goal = spec[1] * (0.35 + 0.65 * throttle) - fwd.y * 80.0
	speed = move_toward(speed, goal, 60.0 * delta)
	position += fwd * speed * delta
	if speed < spec[1] * 0.35:
		position.y -= 40.0 * delta
	position.x = wrapf(position.x, -5000, 5000)
	position.z = wrapf(position.z, -5000, 5000)
	if position.y < main.height(position.x, position.z) + 3:
		damage(9999)
