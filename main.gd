extends Node3D
const Jet = preload("res://jet.gd")
const Shot = preload("res://shot.gd")
const Hud = preload("res://hud.gd")

# [الاسم، السرعة، المناورة، الدرع، الصواريخ، القنابل]
const PLANES = [["F-16 (USA)",260,1.5,100,6,4],["Su-35 (RUS)",270,1.6,120,8,4],
	["Rafale (FRA)",255,1.55,110,6,6],["J-20 شبح (CHN)",280,1.3,100,6,2],
	["A-10 هجوم أرضي (USA)",180,1.1,220,8,12],["Tu-160 قاذفة (RUS)",230,0.7,260,4,30]]
# [الاسم، لون الأرض، لون السماء، ارتفاع التضاريس، نوع الزينة]
const MAPS = [["ثلج / Alpine",Color(.9,.93,.97),Color(.45,.6,.8),700.0,""],
	["مدينة",Color(.3,.32,.33),Color(.55,.6,.7),60.0,"city"],
	["غابة",Color(.13,.32,.12),Color(.35,.55,.85),300.0,"tree"],
	["صحراء",Color(.8,.65,.4),Color(.75,.65,.55),220.0,""]]
static var cfg = {"plane":0,"map":0,"quality":1,"fps":60,"sens":1.0,"gyro":false,"invert":false}

var noise = FastNoiseLite.new()
var player
var hud
var cam = Camera3D.new()
var cockpit = false
var targets = []
var shots = []

func _ready():
	Engine.max_fps = cfg.fps
	noise.frequency = 0.0005
	noise.seed = cfg.map + 7
	hud = Hud.new()
	hud.main = self
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	menu(layer)

func menu(layer):
	var box = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	layer.add_child(box)
	option(box, "plane", PLANES.map(func(p): return p[0]), range(PLANES.size()))
	option(box, "map", MAPS.map(func(m): return m[0]), range(MAPS.size()))
	option(box, "quality", ["جودة منخفضة","جودة متوسطة","جودة عالية"], [0,1,2])
	option(box, "fps", ["30 FPS","60 FPS"], [30,60])
	option(box, "sens", ["حساسية 0.6","حساسية 1.0","حساسية 1.5"], [0.6,1.0,1.5])
	option(box, "gyro", ["جويستيك","إمالة الهاتف"], [false,true])
	option(box, "invert", ["محور عادي","عكس محور الصعود"], [false,true])
	var go = Button.new()
	go.text = "ابدأ المهمة"
	go.custom_minimum_size = Vector2(420, 70)
	go.pressed.connect(func():
		box.queue_free()
		start())
	box.add_child(go)

func option(box, key, names, values):
	var o = OptionButton.new()
	o.custom_minimum_size = Vector2(420, 56)
	for n in names:
		o.add_item(n)
	o.select(values.find(cfg[key]))
	o.item_selected.connect(func(i): cfg[key] = values[i])
	box.add_child(o)

func height(x, z):
	return maxf(0.0, noise.get_noise_2d(x, z) + 0.15) * MAPS[cfg.map][3]

func mat(color):
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func box_mesh(size, color):
	var n = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = size
	b.material = mat(color)
	n.mesh = b
	return n

func scatter(mesh, count, spread, place):
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var x = randf_range(-spread, spread)
		var z = randf_range(-spread, spread)
		mm.set_instance_transform(i, place.call(x, z))
	var node = MultiMeshInstance3D.new()
	node.multimesh = mm
	add_child(node)

func world():
	var map = MAPS[cfg.map]
	var q = cfg.quality
	var sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(randf_range(-60,-20), randf_range(0,360), 0)
	sun.shadow_enabled = q > 0
	sun.directional_shadow_max_distance = 600.0 * q
	add_child(sun)
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = map[2]
	sky_mat.sky_horizon_color = map[2].lightened(0.5)
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.fog_enabled = true
	env.fog_light_color = map[2].lightened(0.4)
	env.fog_density = [0.0004, 0.00025, 0.00015][q]
	var we = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	get_viewport().scaling_3d_scale = [0.6, 0.8, 1.0][q]
	get_viewport().msaa_3d = Viewport.MSAA_2X if q == 2 else Viewport.MSAA_DISABLED

	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n = [80, 128, 180][q]
	var step = 10000.0 / n
	for i in n:
		for j in n:
			var x = -5000 + i * step
			var z = -5000 + j * step
			for o in [[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]]:
				var vx = x + o[0] * step
				var vz = z + o[1] * step
				st.add_vertex(Vector3(vx, height(vx, vz), vz))
	st.generate_normals()
	st.set_material(mat(map[1]))
	var ground = MeshInstance3D.new()
	ground.mesh = st.commit()
	add_child(ground)

	if map[4] == "tree":
		var cone = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 7.0
		cone.height = 22.0
		cone.material = mat(Color(.05,.2,.08))
		scatter(cone, 1500 * (q + 1), 4000, func(x, z): return Transform3D(Basis(), Vector3(x, height(x, z) + 11, z)))
	elif map[4] == "city":
		var b = BoxMesh.new()
		b.material = mat(Color(.6,.63,.7))
		scatter(b, 600 * (q + 1), 2500, func(x, z):
			var h = randf_range(20, 160)
			return Transform3D(Basis.from_scale(Vector3(40, h, 40)), Vector3(x, height(x, z) + h / 2, z)))
	var puff = SphereMesh.new()
	puff.radius = 120.0
	puff.height = 70.0
	puff.material = mat(Color(1,1,1,.28))
	scatter(puff, 60 + 60 * q, 5000, func(x, z): return Transform3D(Basis(), Vector3(x, randf_range(900, 1200), z)))

func start():
	world()
	player = spawn(PLANES[cfg.plane], Vector3(0, 800, 2500), true, false)
	for i in 4:
		spawn(PLANES[randi() % 4], Vector3(-900 + i * 600, randf_range(700, 1000), -1500), false, false)
	for i in 5:
		var x = -1500 + i * 750
		var z = randf_range(-2500, -500)
		spawn(["دفاع جوي",0,0,80,99,0], Vector3(x, height(x, z) + 6, z), false, true)
	cam.far = 9000
	add_child(cam)
	cam.current = true
	hud.playing = true

func spawn(spec, pos, is_player, is_ground):
	var j = Jet.new()
	j.setup(self, spec, is_player, is_ground)
	j.position = pos
	add_child(j)
	if not is_player:
		targets.append(j)
	return j

func fire(kind, owner_jet, target = null):
	var s = Shot.new()
	s.setup(self, kind, owner_jet, target)
	add_child(s)
	shots.append(s)

func boom(pos, size):
	for layer in [[Color(1,.6,.1), 60.0, 0.7], [Color(.2,.2,.2,.7), 20.0, 2.0]]:
		var p = CPUParticles3D.new()
		var m = SphereMesh.new()
		m.radius = size
		m.height = size * 2
		m.material = mat(layer[0])
		p.mesh = m
		p.position = pos
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 12 + 8 * cfg.quality
		p.lifetime = layer[2]
		p.spread = 180.0
		p.initial_velocity_max = layer[1]
		p.gravity = Vector3.ZERO
		add_child(p)
		p.emitting = true
		get_tree().create_timer(3.0).timeout.connect(p.queue_free)
	if player and pos.distance_to(player.position) < 300:
		hud.shake = 1.0

func _process(delta):
	if not player:
		return
	var b = player.global_basis
	if cockpit:
		cam.global_transform = Transform3D(b, player.position + b.y * 2.0 - b.z * 4.0)
	else:
		var want = player.position + b.z * 28.0 + b.y * 8.0
		cam.position = cam.position.lerp(want, minf(1.0, 8.0 * delta))
		cam.look_at(player.position - b.z * 30.0, b.y)
	hud.shake = maxf(0.0, hud.shake - delta * 2.0)
	cam.h_offset = randf_range(-1, 1) * hud.shake
	cam.v_offset = randf_range(-1, 1) * hud.shake
