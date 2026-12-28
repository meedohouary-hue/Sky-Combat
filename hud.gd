extends Control
var main
var playing = false
var stick = Vector2.ZERO
var stick_id = -1
var held = {}
var throttle = 0.7
var shake = 0.0
var gun_wait = 0.0

func _ready():
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func buttons():
	var s = size
	return {"gun": Vector2(s.x-120, s.y-130), "missile": Vector2(s.x-280, s.y-90),
		"bomb": Vector2(s.x-100, s.y-300), "cam": Vector2(s.x-90, 90),
		"up": Vector2(360, s.y-220), "down": Vector2(360, s.y-90), "menu": Vector2(70, 70)}

func lock_target():
	var best = null
	var p = main.player
	for t in main.targets:
		var to = t.position - p.position
		if to.length() < 2500 and (-p.global_basis.z).angle_to(to) < 0.5:
			if best == null or to.length() < p.position.distance_to(best.position):
				best = t
	return best

func _input(e):
	if not playing:
		return
	if e is InputEventScreenTouch:
		if not e.pressed:
			held.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				stick = Vector2.ZERO
			return
		for k in buttons():
			if e.position.distance_to(buttons()[k]) < 70:
				held[e.index] = k
				press(k)
				return
		if e.position.x < size.x * 0.4:
			stick_id = e.index
	if (e is InputEventScreenDrag or e is InputEventScreenTouch) and e.index == stick_id:
		stick = ((e.position - Vector2(170, size.y - 170)) / 110.0).limit_length(1.0)

func press(k):
	var p = main.player
	if k == "menu":
		get_tree().reload_current_scene()
	elif k == "cam":
		main.cockpit = not main.cockpit
		p.visible = not main.cockpit and p.hp > 0
	elif p.hp <= 0:
		return
	elif k == "missile" and p.missiles > 0:
		p.missiles -= 1
		main.fire("missile", p, lock_target())
	elif k == "bomb" and p.bombs > 0:
		p.bombs -= 1
		main.fire("bomb", p)

func _process(delta):
	if not playing:
		return
	gun_wait -= delta
	for k in held.values():
		if k == "gun" and gun_wait <= 0 and main.player.hp > 0:
			gun_wait = 0.09
			main.fire("gun", main.player)
		if k == "up" or k == "down":
			throttle = clampf(throttle + (delta if k == "up" else -delta), 0.0, 1.0)
	queue_redraw()

func bar(pos, w, ratio, color):
	draw_rect(Rect2(pos, Vector2(w, 10)), Color(0,0,0,.6))
	draw_rect(Rect2(pos, Vector2(w * clampf(ratio, 0, 1), 10)), color)

func text(pos, t, s = 22):
	draw_string(ThemeDB.fallback_font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s)

func _draw():
	if not playing:
		return
	var p = main.player
	var cam = main.cam
	bar(Vector2(140, 30), 260, p.hp / p.max_hp, Color.GREEN)
	text(Vector2(140, 70), "SPD %d  ALT %d  THR %d%%" % [p.speed * 3.6, p.position.y, throttle * 100])
	text(Vector2(140, 100), "MSL %d  BOMB %d  FPS %d" % [p.missiles, p.bombs, Engine.get_frames_per_second()])
	var lock = lock_target()
	for t in main.targets:
		if cam.is_position_behind(t.position):
			continue
		var s = cam.unproject_position(t.position)
		bar(s + Vector2(-30, -35), 60, t.hp / t.max_hp, Color.RED)
		if t == lock:
			draw_arc(s, 28, 0, TAU, 24, Color.RED, 3)
	draw_arc(size / 2, 16, 0, TAU, 24, Color.GREEN, 2)
	if main.cockpit:
		draw_colored_polygon(PackedVector2Array([Vector2(0, size.y), Vector2(size.x * .2, size.y * .78), Vector2(size.x * .8, size.y * .78), Vector2(size.x, size.y)]), Color(.08,.09,.1))
	var c = Vector2(size.x / 2, size.y - 100)
	draw_circle(c, 90, Color(0,.15,0,.7))
	draw_arc(c, 90, 0, TAU, 48, Color.GREEN, 2)
	draw_circle(c, 4, Color.CYAN)
	var yaw = p.global_rotation.y
	for o in main.targets + main.shots:
		var rel = o.position - p.position
		var at = c + (Vector2(rel.x, rel.z).rotated(yaw) * 0.03).limit_length(84)
		if o in main.shots:
			if o.from != p and o.kind == "missile":
				draw_circle(at, 4, Color.YELLOW)
				text(Vector2(size.x / 2 - 90, 140), "⚠ صاروخ قادم!", 30)
		else:
			if o.is_ground:
				draw_rect(Rect2(at - Vector2(4,4), Vector2(8,8)), Color.ORANGE)
			else:
				draw_circle(at, 5, Color.RED)
			if absf(rel.y) > 100:
				text(at + Vector2(5, 5), "▲" if rel.y > 0 else "▼", 14)
	var b = buttons()
	var names = {"gun":"GUN","missile":"MSL","bomb":"BOMB","cam":"CAM","up":"+","down":"-","menu":"MENU"}
	for k in b:
		draw_circle(b[k], 58, Color(1,1,1,.18))
		text(b[k] + Vector2(-24, 8), names[k])
	if not main.cfg.gyro:
		var j = Vector2(170, size.y - 170)
		draw_arc(j, 110, 0, TAU, 40, Color.WHITE, 3)
		draw_circle(j + stick * 110, 40, Color(1,1,1,.4))
	if p.hp <= 0 or main.targets.is_empty():
		text(size / 2 - Vector2(130, 60), "سقطت الطائرة" if p.hp <= 0 else "تمت المهمة!", 48)
