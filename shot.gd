extends Node3D
var main
var kind
var from
var target
var vel = Vector3.ZERO
var life = 8.0

func setup(m, k, o, t):
	main = m
	kind = k
	from = o
	target = t
	position = o.position - o.global_basis.z * 12.0
	var fwd = -o.global_basis.z
	vel = fwd * (900.0 if k == "gun" else o.speed + (100.0 if k == "missile" else 0.0))
	if k == "gun":
		life = 1.5
	var size = {"gun": Vector3(.4,.4,.4), "missile": Vector3(1,1,3), "bomb": Vector3(2,2,3)}[k]
	add_child(main.box_mesh(size, Color(1,.85,.2) if k == "gun" else Color.WHITE))

func end(hit):
	if kind != "gun":
		main.boom(position, 10.0 if kind == "bomb" else 4.0)
	elif hit:
		main.boom(position, 1.0)
	main.shots.erase(self)
	queue_free()

func _process(delta):
	life -= delta
	if kind == "bomb":
		vel.y -= 30.0 * delta
	elif kind == "missile" and is_instance_valid(target) and target.hp > 0:
		var turn = 1.2 if target == main.player else 2.5
		vel = vel.normalized().slerp((target.position - position).normalized(), minf(1.0, turn * delta)) * move_toward(vel.length(), 420.0, 200.0 * delta)
	position += vel * delta
	var list = main.targets if from == main.player else [main.player]
	for t in list.duplicate():
		var reach = 25.0 if t.is_ground else 15.0
		if position.distance_to(t.position) < reach:
			if kind == "bomb":
				continue
			t.damage(8.0 if kind == "gun" else 60.0)
			end(true)
			return
	if life <= 0 or position.y < main.height(position.x, position.z):
		if kind == "bomb":
			for t in list.duplicate():
				if position.distance_to(t.position) < 80:
					t.damage(150.0)
		end(false)
