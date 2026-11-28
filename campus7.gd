extends Node3D
## Visual and interaction upgrades; original four activity state machines retained.
var game
var mats: Dictionary = {}
var tools: Dictionary = {}
var held := ""
var held_hand: Node3D
var held_visual: Node3D
var menu: Node3D
var menu_text: Label3D
var menu_open := false
var menu_latch := false
var comfort := true
var marker: MeshInstance3D
var overview: Camera3D
var wide := false
var voice: AudioStreamPlayer
var audio: AudioStreamPlayer3D
var paper: Node3D
var paper_home := Vector3.ZERO
var paper_design: MeshInstance3D
var menu_labs: Array[StaticBody3D] = []
var menu_colors := [Color("5bb8f7"), Color("f9ba58"), Color("ec83c8"), Color("65daa0")]
var last_progress := -1
var last_circuit := false
var physical_switch: Node3D
var microscope: Node3D
var quality := false
var timer := 0.0
var screen_leds: Array[MeshInstance3D] = []

func material(color: Color, glow: bool = false) -> StandardMaterial3D:
	var key := color.to_html() + str(glow)
	if not mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.66
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mats[key] = m
	return mats[key]

func mesh_at(parent: Node3D, mesh: Mesh, p: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	parent.add_child(n)
	n.position = p
	return n

func box(parent: Node3D, p: Vector3, size: Vector3, color: Color, glow: bool = false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh_at(parent, shape, p, material(color, glow))

func cylinder(parent: Node3D, p: Vector3, r: float, h: float, color: Color, glow: bool = false) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = r
	shape.bottom_radius = r
	shape.height = h
	shape.radial_segments = 24
	return mesh_at(parent, shape, p, material(color, glow))

func text_at(parent: Node3D, p: Vector3, message: String, width: float, height: float, color: Color = Color.WHITE) -> Label3D:
	var t := Label3D.new()
	t.text = message
	t.font_size = 48
	t.pixel_size = 0.004
	t.modulate = color
	t.outline_size = 0
	parent.add_child(t)
	t.position = p
	game._fit_label(t, width, height)
	return t

func setup(root: Node3D) -> void:
	game = root
	_build_windows()
	_build_spawn()
	_upgrade_materials()
	_clean_scene()
	_build_exhibits()
	_build_menu()
	_build_audio()
	_build_hands()
	_batch_decor()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.20
	disc.bottom_radius = 0.20
	disc.height = 0.015
	marker = mesh_at(self, disc, Vector3.ZERO, material(Color("57eac0"), true))
	marker.hide()
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	overview = Camera3D.new()
	add_child(overview)
	overview.position = Vector3(0, 25.0, 15.0)
	overview.rotation_degrees = Vector3(-60, 0, 0)
	overview.fov = 70
	quality = false
	apply_quality()

func _build_windows() -> void:
	var arch: Node3D = game.get_node("Architecture")
	for n in ["WallX0", "WallX1", "BaseX0", "BaseX1", "StripX0", "StripX1"]:
		arch.get_node(n).hide()
	game.get_node("CampusWest").hide()
	game.get_node("CampusEast").hide()
	var wall := Color("e9e3d8")
	var frame := Color("264b65")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.68, 0.85, 0.95, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.17
	for side in [-1.0, 1.0]:
		var x: float = 13.0 * side
		box(self, Vector3(x, 0.88, 0), Vector3(0.22, 1.76, 22), wall)
		box(self, Vector3(x, 4.54, 0), Vector3(0.22, 1.32, 22), wall)
		box(self, Vector3(x - side * 0.13, 0.22, 0), Vector3(0.08, 0.44, 22), frame)
		# Central solid wall supports the existing welcome navigation.
		box(self, Vector3(x, 2.82, 0), Vector3(0.22, 2.12, 7.20), wall)
		for z in [-10.62, -6.92, 6.92, 10.62]:
			box(self, Vector3(x, 2.82, z), Vector3(0.22, 2.12, 0.76), wall)
		for z in [-8.77, -5.06, 5.06, 8.77]:
			var w := 2.94 if absf(z) > 7.0 else 2.92
			var pane := BoxMesh.new()
			pane.size = Vector3(0.035, 2.05, w)
			var m := mesh_at(self, pane, Vector3(x, 2.82, z), glass)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for dz in [-w / 2, 0.0, w / 2]:
				box(self, Vector3(x, 2.82, z + dz), Vector3(0.27, 2.14, 0.075), frame)
			for y in [1.76, 2.82, 3.88]:
				box(self, Vector3(x, y, z), Vector3(0.27, 0.075, w + 0.075), frame)
			box(self, Vector3(x - side * 0.10, 1.71, z), Vector3(0.46, 0.08, w + 0.18), Color("d2d0c6"))
		# Exterior is visible through real apertures; it is intentionally not walkable.
		box(self, Vector3(side * 19.5, -0.25, 0), Vector3(13, 0.45, 28), Color("7e956c"))
		box(self, Vector3(side * 15.0, -0.005, 0), Vector3(2.6, 0.12, 23), Color("c1bdb1"))
		box(self, Vector3(side * 24.0, 2.4, 0), Vector3(2.5, 4.8, 25), Color("ded7c4"))
		for z in range(-10, 11, 3):
			for y in [1.4, 3.35]:
				box(self, Vector3(side * 22.73, y, z), Vector3(0.035, 1.05, 1.6), Color("64889c"))
		for z in [-9.0, -3.0, 3.0, 9.0]:
			var trunk := Vector3(side * 18.3, 0.9, z)
			cylinder(self, trunk, 0.13, 1.8, Color("78583d"))
			for j in range(3):
				var sphere := SphereMesh.new()
				sphere.radius = 0.86
				sphere.height = 1.72
				sphere.radial_segments = 12
				sphere.rings = 8
				mesh_at(self, sphere, trunk + Vector3(0.25 * (j - 1), 1.2 + 0.45 * j, 0.16 * (j - 1)), material(Color("537b43") if j % 2 == 0 else Color("719451")))
		for z in range(-11, 12):
			box(self, Vector3(side * 20.9, 0.65, z), Vector3(0.07, 1.3, 0.07), frame)
		box(self, Vector3(side * 20.9, 1.26, 0), Vector3(0.07, 0.08, 22), frame)
		box(self, Vector3(side * 20.9, 0.24, 0), Vector3(0.07, 0.08, 22), frame)

func _build_spawn() -> void:
	var welcome: Node3D = game.get_node("Welcome")
	for n in welcome.get_children():
		if str(n.name).begins_with("Ring") or n.name == "SpawnDisc" or n.name == "FloorTitle":
			n.hide()
	# Flat floor medallion, no obstacle and no visible elevated platform.
	var spawn_disc := cylinder(self, Vector3(0, 0.010, 0), 1.88, 0.014, Color("183d61"), true)
	(spawn_disc.mesh as CylinderMesh).radial_segments = 96
	spawn_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := TorusMesh.new()
	ring.inner_radius = 1.80
	ring.outer_radius = 1.85
	ring.rings = 64
	ring.ring_segments = 8
	var spawn_ring := mesh_at(self, ring, Vector3(0, 0.035, 0), material(Color("82dfff"), true))
	spawn_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := text_at(self, Vector3(0, 0.040, 0.47), "BENVENUTI\nMEDI VR", 2.65, 0.77)
	label.rotation_degrees.x = -90
	var logo := Sprite3D.new()
	logo.texture = preload("res://assets/school_logo.png")
	logo.pixel_size = 0.0026
	logo.position = Vector3(0, 0.042, -0.65)
	logo.rotation_degrees.x = -90
	logo.shaded = false
	add_child(logo)

func _upgrade_materials() -> void:
	var slab: MeshInstance3D = game.get_node("Architecture/Floor/Slab")
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_texture = preload("res://assets/v7/tile.png")
	floor_mat.uv1_triplanar = true
	floor_mat.uv1_world_triplanar = true
	floor_mat.uv1_scale = Vector3(0.85, 0.85, 0.85)
	floor_mat.roughness = 0.78
	slab.material_override = floor_mat
	var contact := StandardMaterial3D.new()
	contact.albedo_texture = preload("res://assets/v7/contact.png")
	contact.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	contact.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for lab_name in game.lab_names:
		var lab: Node3D = game.get_node(lab_name)
		for n in ["Desk", "M5SideCabL", "M5SideCabR"]:
			var furniture: MeshInstance3D = lab.get_node(n)
			var bounds := furniture.get_aabb()
			var shadow := PlaneMesh.new()
			shadow.size = Vector2(bounds.size.x + 0.30, bounds.size.z + 0.32)
			var m := mesh_at(lab, shadow, Vector3(furniture.position.x, 0.067, furniture.position.z), contact)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _clean_scene() -> void:
	for lab_name in game.lab_names:
		var lab: Node3D = game.get_node(lab_name)
		for n in ["M5Entrance", "M5TaskBadge", "M5TaskBadgeText"]:
			lab.get_node(n).hide()
		game._set_button_active(lab.get_node("Return"), false)
		for n in lab.get_children():
			var name_s := str(n.name)
			if name_s.begins_with("M5FrontTop") or name_s.begins_with("M5SideTop") or name_s.begins_with("M5PostCap"):
				n.scale.y *= 0.38
			if name_s.begins_with("V6ZoneNumber"):
				n.hide()
	var arch: Node3D = game.get_node("Architecture")
	for n in arch.get_children():
		if str(n.name).begins_with("V6WoodSlat"):
			n.hide()
		if str(n.name).begins_with("Door"):
			n.hide()
	# Replace dead doors with two slim school information displays.
	for side in [-1.0, 1.0]:
		var sign := Node3D.new()
		add_child(sign)
		sign.position = Vector3(0, 1.55, 10.56 * side)
		if side > 0: sign.rotation.y = PI
		box(sign, Vector3.ZERO, Vector3(1.72, 1.75, 0.10), Color("173b58"))
		text_at(sign, Vector3(0, 0.55, 0.065), "IL TUO FUTURO\nINIZIA QUI", 1.50, 0.36)
		text_at(sign, Vector3(0, -0.04, 0.065), "Biennio comune\nQuattro indirizzi\nLaboratori e progetti", 1.47, 0.58, Color("c9e8f4"))
		text_at(sign, Vector3(0, -0.63, 0.065), "itimedi.edu.it", 1.44, 0.18, Color("8de4e9"))

func _target(parent: Node3D, at: Vector3, size: Vector3, action: String, caption: String = "") -> StaticBody3D:
	var b := StaticBody3D.new()
	parent.add_child(b)
	b.position = at
	b.collision_layer = 2
	b.collision_mask = 0
	b.set_meta("action", action)
	b.set_meta("caption", caption)
	var col := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	col.shape = s
	b.add_child(col)
	return b

func _tool(parent: Node3D, id: String, at: Vector3, color: Color, caption: String, size: Vector3) -> void:
	var b := _target(parent, at, size + Vector3(0.15, 0.18, 0.15), "pick_" + id, caption)
	var visual := Node3D.new()
	b.add_child(visual)
	if id in ["sample", "indicator"]:
		cylinder(visual, Vector3.ZERO, 0.055, 0.21, color)
		cylinder(visual, Vector3(0, 0.115, 0), 0.057, 0.025, Color("ecedf0"))
	else:
		box(visual, Vector3.ZERO, size, color)
	if id == "battery":
		for x in [-0.07, 0.07]:
			cylinder(visual, Vector3(x, 0.073, 0), 0.022, 0.027, Color("c8cdd3"))
	if id == "cable":
		box(visual, Vector3(0.0, 0.015, 0.16), Vector3(0.035, 0.035, 0.28), color)
		box(visual, Vector3(0, 0.01, -0.08), Vector3(0.095, 0.065, 0.07), Color("c3c8cb"))
	var badge_width := 0.42 if id in ["sample", "indicator"] else 0.36
	box(b, Vector3(0, 0.235, 0.025), Vector3(badge_width, 0.13, 0.024), Color("183b55"), true)
	text_at(b, Vector3(0, 0.235, 0.042), caption, badge_width - 0.045, 0.085)
	tools[id] = {"body": b, "visual": visual, "at": visual.transform}

func _build_exhibits() -> void:
	var net: Node3D = game.get_node("Informatica")
	var ele: Node3D = game.get_node("Elettronica")
	var art: Node3D = game.get_node("Grafica")
	var chem: Node3D = game.get_node("Chimica")
	# Dedicated small pads in front of original bench, not overlapping screen controls.
	_tool(net, "cable", Vector3(-2.28, 1.13, 0.62), Color("198cd7"), "CAVO", Vector3(0.12, 0.065, 0.14))
	_target(net, Vector3(-0.77, 1.13, 0.45), Vector3(0.88, 0.24, 0.32), "socket_net", "Inserisci nello switch / invia dati")
	_tool(ele, "battery", Vector3(-2.95, 1.12, 0.60), Color("c79e3d"), "PILA", Vector3(0.22, 0.13, 0.12))
	_target(ele, Vector3(-2.65, 1.24, 0.13), Vector3(0.55, 0.32, 0.37), "socket_power", "Collega la batteria")
	physical_switch = _target(ele, Vector3(-1.65, 1.15, 0.56), Vector3(0.35, 0.25, 0.25), "physical_circuit", "Aziona interruttore")
	box(physical_switch, Vector3.ZERO, Vector3(0.28, 0.10, 0.20), Color("2a3541"))
	box(physical_switch, Vector3(0, 0.08, 0), Vector3(0.10, 0.12, 0.10), Color("d5a23e"))
	_tool(chem, "sample", Vector3(-2.45, 1.16, 0.60), Color("e5c3e9"), "CAMPIONE", Vector3(0.10, 0.21, 0.10))
	_tool(chem, "indicator", Vector3(-1.94, 1.16, 0.58), Color("7961ba"), "INDICATORE", Vector3(0.10, 0.21, 0.10))
	_target(chem, Vector3(-0.82, 1.37, 0.10), Vector3(0.62, 0.58, 0.62), "socket_chem", "Versa nel becher")
	# Graphic output tray sits on the free front edge of the desk.
	box(art, Vector3(-2.72, 1.13, 0.58), Vector3(0.62, 0.19, 0.28), Color("354658"))
	box(art, Vector3(-2.72, 1.14, 0.725), Vector3(0.47, 0.025, 0.008), Color("172c3c"))
	paper = Node3D.new()
	art.add_child(paper)
	paper_home = Vector3(-2.72, 1.14, 0.76)
	paper.position = paper_home
	var sheet := box(paper, Vector3.ZERO, Vector3(0.42, 0.012, 0.28), Color("f7f3e9"))
	paper_design = box(paper, Vector3(0, 0.008, 0), Vector3(0.35, 0.009, 0.21), Color("285b9d"))
	var printed := text_at(paper, Vector3(0, 0.014, 0), "MEDI / OPEN DAY", 0.31, 0.08)
	printed.rotation_degrees.x = -90
	paper.hide()
	# Optional microscopy demonstration, accessible without completing the pH exercise.
	microscope = _target(chem, Vector3(3.65, 1.47, 2.07), Vector3(0.45, 0.55, 0.55), "micro", "Osserva un campione al microscopio")
	var micro_label := text_at(microscope, Vector3(0, 0.42, 0), "MICROSCOPIO", 0.80, 0.16, Color("184831"))
	micro_label.rotation.y = -PI / 2
	# Animate existing switch LEDs without introducing new geometry.
	for n in net.get_children():
		if str(n.name).begins_with("V6Activity") and n is MeshInstance3D:
			screen_leds.append(n)

func _build_menu() -> void:
	menu = Node3D.new()
	menu.name = "TravelPassport"
	add_child(menu)
	box(menu, Vector3.ZERO, Vector3(0.94, 0.79, 0.035), Color("15374e"), true)
	menu_text = text_at(menu, Vector3(0, 0.29, 0.026), "PASSAPORTO  0/4", 0.84, 0.10)
	for i in range(4):
		var y := 0.12 - float(floori(float(i) / 2.0)) * 0.16
		var x := -0.22 if i % 2 == 0 else 0.22
		var b: StaticBody3D = game._add_button(menu, "LabMenu%d" % i, "go_%d" % i, game.lab_names[i], Vector3(x, y, 0.025), 1.0, Color("24516b"))
		_size_menu_button(b, Vector3(0.41, 0.132, 0.048))
		menu_labs.append(b)
	for spec in [["menu_center", "CENTRO", -0.22, -0.20], ["menu_comfort", "COMFORT", 0.22, -0.20], ["menu_close", "CHIUDI", 0.0, -0.33]]:
		var b: StaticBody3D = game._add_button(menu, str(spec[0]), str(spec[0]), str(spec[1]), Vector3(float(spec[2]), float(spec[3]), 0.025), 1.0, Color("28546b"))
		_size_menu_button(b, Vector3(0.41, 0.104, 0.048))
	_set_menu(false)

func _size_menu_button(b: StaticBody3D, dimensions: Vector3) -> void:
	var face := b.get_node("Face") as MeshInstance3D
	(face.mesh as BoxMesh).size = dimensions
	var hit := b.get_node("Hit") as CollisionShape3D
	(hit.shape as BoxShape3D).size = dimensions + Vector3(0, 0, 0.016)
	game._fit_button(b)

func _set_menu(open: bool) -> void:
	menu_open = open
	menu.visible = open
	for n in menu.get_children():
		if n is StaticBody3D:
			n.collision_layer = 2 if open else 0

func toggle_menu() -> void:
	_set_menu(not menu_open)
	if menu_open:
		var head: Camera3D = game.xr_camera if game.vr else game.camera
		menu.global_transform = head.global_transform
		menu.global_position += -head.global_basis.z * 1.35

func _build_hands() -> void:
	for h in [game.left, game.right]:
		var model := h.get_node("Controller") as MeshInstance3D
		model.hide()
		var palm := box(h, Vector3(0, -0.035, 0.025), Vector3(0.075, 0.05, 0.105), Color("d7e3e7"))
		for i in range(4):
			box(h, Vector3(-0.027 + i * 0.018, -0.035, -0.040), Vector3(0.014, 0.036, 0.055), Color("d7e3e7"))
		box(h, Vector3(0.043, -0.04, 0.016), Vector3(0.023, 0.034, 0.052), Color("d7e3e7"))

func _build_audio() -> void:
	voice = AudioStreamPlayer.new()
	add_child(voice)
	voice.stream = preload("res://assets/v7/welcome.wav")
	voice.volume_db = -8.0
	audio = AudioStreamPlayer3D.new()
	add_child(audio)
	audio.stream = preload("res://assets/v7/chime.wav")
	audio.volume_db = -14.0
	audio.unit_size = 3.0
	voice.play()

func _batch_decor() -> void:
	# Merge static repeated decorative meshes only, preserving all collision and action nodes.
	for parent in [game.get_node("Architecture"), game.get_node("Informatica"), game.get_node("Elettronica"), game.get_node("Grafica"), game.get_node("Chimica")]:
		var groups: Dictionary = {}
		for n in parent.get_children():
			if not n is MeshInstance3D or not n.visible or n.mesh == null or n.material_override == null:
				continue
			var name_s := str(n.name)
			if not (name_s.begins_with("V6CabSeam") or name_s.begins_with("V6RJ45") or name_s.begins_with("StoolLeg") or name_s.begins_with("M5CabHandle")):
				continue
			var key := str(n.mesh.get_instance_id()) + ":" + str(n.material_override.get_instance_id())
			if not groups.has(key): groups[key] = []
			groups[key].append(n)
		for items in groups.values():
			if items.size() < 2: continue
			var first: MeshInstance3D = items[0]
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = first.mesh
			multi.instance_count = items.size()
			var inst := MultiMeshInstance3D.new()
			inst.multimesh = multi
			inst.material_override = first.material_override
			parent.add_child(inst)
			for i in range(items.size()):
				multi.set_instance_transform(i, items[i].transform)
				items[i].hide()

func apply_quality() -> void:
	# The roof does not cast shadows, so the sun is only a weak daylight fill.
	# The four real overhead spotlights cast local shadows in detailed mode.
	game.get_node("Sun").shadow_enabled = false
	for light in game.get_node("Lighting").get_children():
		if light is SpotLight3D:
			light.shadow_enabled = quality and not OS.has_feature("android") and not OS.has_feature("web")
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED

func toggle_overview() -> void:
	if game.vr: return
	wide = not wide
	var arch: Node3D = game.get_node("Architecture")
	for n in arch.get_children():
		if str(n.name).begins_with("Ceiling"):
			n.visible = not wide
	if wide:
		_set_menu(false)
		overview.make_current()
	else:
		game.camera.make_current()

func update_pointer(hit: Dictionary) -> void:
	marker.hide()
	if not game.vr or menu_open or not comfort:
		return
	if not hit.is_empty() and hit["collider"].get_meta("action", "") == "floor":
		var p: Vector3 = hit["position"]
		marker.global_position = p + Vector3(0, 0.078, 0)
		marker.material_override = material(Color("56e5af") if game._can_stand(game._safe_position(p)) else Color("e26961"), true)
		marker.show()

func _release() -> void:
	if held != "":
		var data: Dictionary = tools[held]
		if is_instance_valid(held_visual): held_visual.queue_free()
		data["visual"].show()
		held = ""
		held_visual = null
		held_hand = null

func pick(id: String, hand: Node3D) -> void:
	if not tools.has(id): return
	if held == id:
		_release()
		return
	_release()
	held = id
	held_hand = hand
	var data: Dictionary = tools[id]
	var source: Node3D = data["visual"]
	held_visual = source.duplicate() as Node3D
	var anchor: Node3D = hand if hand != null else game.camera
	anchor.add_child(held_visual)
	held_visual.position = Vector3(0.16, -0.12, -0.38)
	source.hide()

func action(action_name: String, hand: Node3D) -> bool:
	if action_name.begins_with("pick_"):
		pick(action_name.trim_prefix("pick_"), hand)
		return true
	match action_name:
		"socket_net":
			if held == "cable":
				if game.network_step == 0: game._execute("net_correct")
				if game.network_step == 1: game._execute("net_link")
				_release()
			elif game.network_step == 2: game._execute("net_link")
			else: game._status("Informatica", "Prendi il cavo sul banco,\npoi punta lo switch.")
		"socket_power":
			if held == "battery":
				game._execute("power")
				_release()
			else: game._status("Elettronica", "Prendi la pila sul banco\ne collegala qui.")
		"physical_circuit": game._execute("circuit")
		"socket_chem":
			if held == "sample":
				game._execute("chem_a")
				_release()
			elif held == "indicator":
				game._execute("chem_b")
				_release()
			else: game._status("Chimica", "Prendi un campione o\nl'indicatore e versa qui.")
		"micro": game._status("Chimica", "Osserva le cellule illustrate:\nmembrana, citoplasma e nucleo.")
		"menu_center":
			game._execute("center")
			_set_menu(false)
		"menu_close": _set_menu(false)
		"menu_comfort":
			comfort = not comfort
			menu.get_node("menu_comfort/Text").text = "TELEPORT" if comfort else "MOVIMENTO"
			game._fit_button(menu.get_node("menu_comfort"))
		_:
			if action_name.begins_with("go_"):
				_set_menu(false)
				_release()
			return false
	return true

func update(delta: float) -> void:
	timer += delta
	if game.vr:
		var pressed: bool = game.left.get_is_active() and game.left.is_button_pressed("ax_button" if OS.has_feature("web") else "passport")
		if pressed and not menu_latch: toggle_menu()
		menu_latch = pressed
	if game.circuit_on != last_circuit:
		last_circuit = game.circuit_on
		physical_switch.get_child(2).rotation.x = -0.28 if last_circuit else 0.28
	if game.done["art"] and not paper.visible:
		paper.show()
		paper_design.material_override = game.get_node("Grafica/Poster").material_override
		paper.position = paper_home
		var tween := create_tween()
		tween.tween_property(paper, "position:z", paper_home.z + 0.10, 0.55)
	var count: int = game._count()
	if count != last_progress:
		menu_text.text = "COMPLIMENTI!  4/4" if count == 4 else "PASSAPORTO  %d/4" % count
		for i in range(4):
			var b := menu_labs[i]
			var stamp := b.get_node("Text") as Label3D
			stamp.text = ("OK · " if game.done[game.lab_keys[i]] else "") + str(game.lab_names[i])
			stamp.modulate = menu_colors[i]
			game._fit_button(b)
		game._fit_label(menu_text, 0.84, 0.10)
		if count > last_progress and last_progress >= 0:
			var head: Node3D = game.xr_camera if game.vr else game.camera
			audio.global_position = head.global_position - head.global_basis.z * 1.5
			audio.play()
		last_progress = count
	if int(timer * 5) != int((timer - delta) * 5):
		for i in range(screen_leds.size()):
			screen_leds[i].material_override = material(Color("76e6aa") if (i + int(timer * 5)) % 3 == 0 else Color("19494b"), true)

func reset() -> void:
	_release()
	_set_menu(false)
	paper.hide()
	paper.position = paper_home
	last_progress = -1
	menu_text.text = "PASSAPORTO  0/4"
	game._fit_label(menu_text, 0.84, 0.10)
	if wide: toggle_overview()
	if is_instance_valid(voice): voice.play()
