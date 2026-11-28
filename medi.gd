extends Node3D
## Four interactive exhibits, desktop and native OpenXR control.
@onready var desktop: Node3D = $DesktopRig
@onready var camera: Camera3D = $DesktopRig/Camera3D
@onready var origin: XROrigin3D = $XROrigin3D
@onready var xr_camera: XRCamera3D = $XROrigin3D/XRCamera3D
@onready var left: XRController3D = $XROrigin3D/LeftHand
@onready var right: XRController3D = $XROrigin3D/RightHand
var vr := false
var done: Dictionary = {"net": false, "circuit": false, "art": false, "chem": false}
var circuit_on := false
var has_a := false
var has_b := false
var alternate := false
var yaw := 0.0
var pitch := 0.0
var click_pending := false
var reset_pending := false
var xr_clicks: Array[XRController3D] = []
var trigger_held: Dictionary = {}
var snap_ready := true
var hovered: StaticBody3D
var hud: Label
var hud_panel: PanelContainer
var elapsed := 0.0
var network_step := 0
var network_sending := false
var packet_time := 0.0
var packet: MeshInstance3D
var battery_on := false
var art_color_set := false
var art_layout_set := false
var sample_kind := 0
var chem_time := 0.0
var tap_cooldown := 0.0
var buttons: Dictionary = {}
var code_screen_material: Material
var tint_cache: Dictionary = {}
var lab_names := ["Informatica", "Elettronica", "Grafica", "Chimica"]
var lab_keys := ["net", "circuit", "art", "chem"]
var lab_colors := [Color("46baff"), Color("ffb444"), Color("f45bbd"), Color("45df94")]
var nav_buttons: Array[StaticBody3D] = []
var obstacles: Array[Rect2] = []
const WALK_MARGIN := 0.25
const CampusUpgrade = preload("res://campus7.gd")
var campus: CampusUpgrade
# WebXR is available only in a browser export. Keep the native OpenXR path.
var webxr
var web_supported := false
var web_layer: CanvasLayer
var web_button: Button
var web_status: Label
var desktop_layer: CanvasLayer


func _ready() -> void:
	code_screen_material = $Informatica/Screen0.material_override
	_build_upgrade()
	_fit_all_labels()
	_build_obstacles()
	# OpenXR is enabled at startup in project.godot. On a normal Mac it is absent.
	var xr_interface := XRServer.find_interface("OpenXR")
	if xr_interface != null and xr_interface.is_initialized():
		vr = true
		get_viewport().use_xr = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.physics_ticks_per_second = 90
		origin.show()
		xr_camera.make_current()
		trigger_held[left] = false
		trigger_held[right] = false
	else:
		origin.hide()
		camera.make_current()
		_make_desktop_hud()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.has_feature("web") else Input.MOUSE_MODE_CAPTURED
	campus = CampusUpgrade.new()
	campus.name = "CampusUpgrade"
	add_child(campus)
	campus.setup(self)
	_reset_exhibits()
	if OS.has_feature("web"):
		_setup_webxr()

func _make_desktop_hud() -> void:
	var layer := CanvasLayer.new()
	desktop_layer = layer
	add_child(layer)
	var ui := Control.new()
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := PanelContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(top)
	hud_panel = top
	top.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	top.offset_left = 18
	top.offset_top = -87
	top.offset_bottom = -12
	var theme_box := StyleBoxFlat.new()
	theme_box.bg_color = Color("102334e8")
	theme_box.set_corner_radius_all(10)
	theme_box.content_margin_left = 16
	theme_box.content_margin_right = 16
	theme_box.content_margin_top = 10
	theme_box.content_margin_bottom = 10
	top.add_theme_stylebox_override("panel", theme_box)
	hud = Label.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_theme_font_size_override("font_size", 14)
	top.add_child(hud)
	var reticle := Label.new()
	ui.add_child(reticle)
	reticle.text = "+"
	reticle.add_theme_font_size_override("font_size", 28)
	reticle.add_theme_color_override("font_color", Color("6ce5f3"))
	reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.offset_left = -18
	reticle.offset_right = 18
	reticle.offset_top = -22
	reticle.offset_bottom = 22
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _setup_webxr() -> void:
	web_layer = CanvasLayer.new()
	web_layer.layer = 20
	add_child(web_layer)
	var panel := PanelContainer.new()
	web_layer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -320
	panel.offset_right = -16
	panel.offset_top = 16
	var style := StyleBoxFlat.new()
	style.bg_color = Color("15374eee")
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	var layout := VBoxContainer.new()
	panel.add_child(layout)
	web_status = Label.new()
	web_status.text = "Controllo compatibilità VR…"
	web_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	web_status.custom_minimum_size.x = 272
	layout.add_child(web_status)
	web_button = Button.new()
	web_button.text = "ENTRA IN VR"
	web_button.custom_minimum_size.y = 46
	web_button.disabled = true
	layout.add_child(web_button)
	web_button.pressed.connect(_start_webxr)
	webxr = XRServer.find_interface("WebXR")
	if webxr == null:
		web_status.text = "Modalità PC · clicca nella stanza per giocare."
		return
	webxr.session_supported.connect(_webxr_supported)
	webxr.session_started.connect(_webxr_started)
	webxr.session_ended.connect(_webxr_ended)
	webxr.session_failed.connect(_webxr_failed)
	webxr.is_session_supported("immersive-vr")

func _webxr_supported(mode: String, supported: bool) -> void:
	if mode != "immersive-vr": return
	web_supported = supported
	web_button.disabled = not supported
	web_status.text = "Quest: usa i controller. PC: clicca nella stanza (Esc libera il mouse)." if supported else "VR non disponibile qui. Usa la modalità PC o apri il link HTTPS nel browser Quest."

func _start_webxr() -> void:
	if not web_supported or webxr == null or vr: return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	web_button.disabled = true
	web_status.text = "Avvio VR…"
	webxr.session_mode = "immersive-vr"
	webxr.requested_reference_space_types = "local-floor"
	webxr.required_features = "local-floor"
	webxr.optional_features = ""
	if not webxr.initialize():
		_webxr_failed("Richiesta VR non avviata. Riprova dal browser Quest via HTTPS.")

func _webxr_started() -> void:
	if campus.wide: campus.toggle_overview()
	campus._set_menu(false)
	campus._release()
	vr = true
	origin.transform = Transform3D.IDENTITY
	left.pose = &"aim"
	right.pose = &"aim"
	trigger_held.clear()
	xr_clicks.clear()
	click_pending = false
	reset_pending = false
	snap_ready = true
	campus.comfort = true
	campus.quality = false
	campus.apply_quality()
	web_layer.hide()
	if is_instance_valid(desktop_layer): desktop_layer.hide()
	origin.show()
	xr_camera.make_current()
	get_viewport().use_xr = true
	if is_instance_valid(campus.voice): campus.voice.play()

func _webxr_ended() -> void:
	get_viewport().use_xr = false
	vr = false
	campus._release()
	campus._set_menu(false)
	campus.marker.hide()
	origin.hide()
	camera.make_current()
	desktop.position = Vector3.ZERO
	_face_forward(0.0)
	if is_instance_valid(desktop_layer): desktop_layer.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	web_layer.show()
	web_button.disabled = not web_supported
	web_status.text = "Sessione VR terminata. Puoi rientrare o giocare sul Mac."

func _webxr_failed(message: String) -> void:
	web_button.disabled = not web_supported
	web_status.text = "Avvio VR non riuscito: " + message
	web_layer.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if vr:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and (campus == null or not campus.wide):
		yaw -= event.relative.x * 0.0025
		pitch = clampf(pitch - event.relative.y * 0.0025, -1.35, 1.35)
		desktop.rotation.y = yaw
		camera.rotation.x = pitch
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			click_pending = true
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_H:
			if is_instance_valid(hud_panel):
				hud_panel.visible = not hud_panel.visible
		elif event.keycode == KEY_M:
			campus.toggle_menu()
		elif event.keycode == KEY_P:
			campus.toggle_overview()
		elif event.keycode == KEY_Q:
			campus.quality = not campus.quality
			campus.apply_quality()
		elif event.keycode == KEY_E:
			click_pending = true
		elif event.keycode == KEY_R:
			reset_pending = true
		elif event.keycode == KEY_C:
			_teleport(Vector3.ZERO)
			_face_forward(0.0)
		elif event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
			_go_lab(event.keycode - KEY_1)

func _physics_process(delta: float) -> void:
	elapsed += delta
	tap_cooldown = maxf(0.0, tap_cooldown - delta)
	_animate_labs(delta)
	campus.update(delta)
	if vr:
		# Optional smooth locomotion on the left stick, relative to headset direction.
		# Teleport remains the default recommended movement for new visitors.
		if left.get_is_active() and not campus.comfort and not campus.menu_open:
			var stick := left.get_vector2("thumbstick" if OS.has_feature("web") else "primary")
			if stick.length() > 0.24:
				var forward := -xr_camera.global_basis.z
				forward.y = 0.0
				if forward.length_squared() > 0.01:
					forward = forward.normalized()
					var sideways := forward.cross(Vector3.UP)
					var head := xr_camera.global_position
					head.y = 0.0
					var motion := (sideways * stick.x + forward * stick.y) * delta * 1.65
					var destination := _walk_position(head, motion)
					origin.global_position += destination - head
		# Comfort-first: trigger on floor to teleport; right stick snap-turn.
		if right.get_is_active():
			var axis := right.get_vector2("thumbstick" if OS.has_feature("web") else "primary")
			if absf(axis.x) > 0.7 and snap_ready:
				_snap_turn(-signf(axis.x) * deg_to_rad(30.0))
				snap_ready = false
			elif absf(axis.x) < 0.3:
				snap_ready = true
		for hand: XRController3D in [left, right]:
			var beam: MeshInstance3D = hand.get_node("Ray")
			hand.visible = hand.get_is_active()
			beam.visible = hand.get_is_active()
			if hand.get_is_active():
				var trigger: float = hand.get_float("trigger")
				if trigger >= 0.72 and not trigger_held.get(hand, false):
					xr_clicks.append(hand)
					trigger_held[hand] = true
				elif trigger <= 0.30:
					trigger_held[hand] = false
				var hit := _ray(hand.global_position, -hand.global_basis.z, 16.0)
				var distance := 5.0
				if not hit.is_empty():
					distance = hand.global_position.distance_to(hit["position"])
				beam.position.z = -distance * 0.5
				beam.scale.z = maxf(0.01, distance / 5.0)
				var clickable: bool = not hit.is_empty() and hit["collider"].has_meta("action") and str(hit["collider"].get_meta("action", "")) != "floor"
				_paint(beam, Color("92ffb5") if clickable else Color("6ce5f3"))
				if hand == right:
					_highlight(hit)
					campus.update_pointer(hit)
			else:
				trigger_held[hand] = false
				if hand == right:
					campus.update_pointer({})
		for hand in xr_clicks.duplicate():
			if hand.get_is_active():
				_interact(_ray(hand.global_position, -hand.global_basis.z, 16.0), hand)
				break
		xr_clicks.clear()
	else:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not campus.menu_open and not campus.wide:
			var move := Vector2.ZERO
			if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): move.y -= 1.0
			if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): move.y += 1.0
			if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): move.x -= 1.0
			if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): move.x += 1.0
			var step := desktop.global_basis * Vector3(move.normalized().x, 0, move.normalized().y)
			desktop.position = _walk_position(desktop.position, step * delta * 3.2)
		var hit := _ray(camera.global_position, -camera.global_basis.z, 16.0) if not campus.wide else {}
		campus.update_pointer(hit)
		if click_pending:
			_interact(hit)
			click_pending = false
		if reset_pending:
			_reset_exhibits()
			_teleport(Vector3.ZERO)
			_face_forward(0.0)
			reset_pending = false
		_highlight(hit)
		_update_hud(hit)
	

func _ray(ray_start: Vector3, direction: Vector3, reach: float) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_start + direction.normalized() * reach, 14)
	return get_world_3d().direct_space_state.intersect_ray(query)

func _interact(hit: Dictionary, hand: XRController3D = null) -> void:
	if hit.is_empty() or tap_cooldown > 0.0:
		return
	var body := hit["collider"] as StaticBody3D
	if body == null:
		return
	tap_cooldown = 0.22
	var action := str(body.get_meta("action", ""))
	if action == "":
		return
	if action == "floor":
		if not campus.menu_open:
			_teleport(hit["position"])
	else:
		if not campus.action(action, hand):
			_execute(action)
		if hand != null and not OS.has_feature("web"):
			hand.trigger_haptic_pulse("haptic", 0.0, 0.22, 0.065, 0.0)

func _teleport(target: Vector3) -> void:
	if is_instance_valid(campus):
		campus._release()
	var dest := _safe_position(target)
	if not _can_stand(dest):
		return
	if vr:
		# Move the tracking origin so the actual head reaches the destination in X/Z.
		var head_offset := xr_camera.global_position - origin.global_position
		origin.global_position = dest - Vector3(head_offset.x, 0, head_offset.z)
	else:
		desktop.position = dest

func _snap_turn(angle: float) -> void:
	var head_pos := xr_camera.global_position
	origin.rotate_y(angle)
	var correction := head_pos - xr_camera.global_position
	origin.global_position += Vector3(correction.x, 0, correction.z)

func _highlight(hit: Dictionary) -> void:
	var candidate: StaticBody3D = null
	if not hit.is_empty():
		var body := hit["collider"] as StaticBody3D
		if body != null and body.has_node("Text") and body.get_meta("action", "floor") != "floor":
			candidate = body
	if candidate == hovered:
		return
	if is_instance_valid(hovered):
		hovered.get_node("Text").outline_size = 0
	hovered = candidate
	if is_instance_valid(hovered):
		hovered.get_node("Text").outline_size = 5

func _update_hud(hit: Dictionary) -> void:
	if not is_instance_valid(hud):
		return
	var prompt := "Esplora i laboratori · M: passaporto · P: panoramica · Q: qualità"
	if not hit.is_empty():
		var body := hit["collider"] as StaticBody3D
		if body != null and body.has_node("Text") and body.get_meta("action", "floor") != "floor":
			prompt = "CLIC / E: " + str(body.get_node("Text").text)
		elif body != null and body.has_meta("caption"):
			prompt = "CLIC / E: " + str(body.get_meta("caption"))
	hud.text = "MEDI VR   |   %d / 4 esperienze\nWASD · Mouse · 1–4: laboratori · R: reset · C: centro · H: info\n%s" % [_count(), prompt]

func _paint(mesh: MeshInstance3D, color: Color, unshaded: bool = true) -> void:
	var key := color.to_html() + str(unshaded)
	if not tint_cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.8
		if unshaded:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tint_cache[key] = material
	mesh.material_override = tint_cache[key]

func _status(lab: String, message: String, success: bool = false) -> void:
	var text := get_node(lab + "/Status") as Label3D
	text.text = message
	text.modulate = Color("9bf1c9") if success else Color("ffffff")
	_fit_label(text, 2.72, 0.32)

func _button_text(path: String, message: String) -> void:
	var text := get_node(path + "/Text") as Label3D
	text.text = message
	_fit_button(text.get_parent() as StaticBody3D)

func _count() -> int:
	var total := 0
	for v in done.values():
		if v: total += 1
	return total

func _progress() -> void:
	for i in range(4):
		var badge := get_node(lab_names[i] + "/CampusProgress") as Label3D
		badge.text = "COMPLETATO" if done[lab_keys[i]] else "DA PROVARE"
		badge.modulate = Color("9bf1c9") if done[lab_keys[i]] else Color("c0ddf0")
		_fit_label(badge, 2.72, 0.17)
	var msg := "ESPERIENZE  %d / 4" % _count()
	if _count() == 4:
		msg = "4 / 4  |  COMPLIMENTI!"
	$Welcome/WelcomeSign0/Progress.text = msg
	$Welcome/WelcomeSign1/Progress.text = msg
	for i in range(nav_buttons.size()):
		var idx := i % 4
		var label := nav_buttons[i].get_node("Text") as Label3D
		label.text = ["1  INFORMATICA", "2  ELETTRONICA", "3  GRAFICA", "4  CHIMICA"][idx] + ("  OK" if done[lab_keys[idx]] else "")
		_fit_button(nav_buttons[i])
		_paint(nav_buttons[i].get_node("Face") as MeshInstance3D, Color("216c54") if done[lab_keys[idx]] else Color("16394c"))


# The interaction panels use the same raycast layer as the original scene.
func _add_button(parent: Node3D, node_name: String, action: String, caption: String, at: Vector3, width: float, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 2
	body.collision_mask = 0
	body.set_meta("action", action)
	parent.add_child(body)
	body.position = at
	var face := MeshInstance3D.new()
	face.name = "Face"
	var box := BoxMesh.new()
	box.size = Vector3(width, 0.34, 0.12)
	face.mesh = box
	body.add_child(face)
	_paint(face, color)
	var label := Label3D.new()
	label.name = "Text"
	label.text = caption
	label.font_size = 35
	label.pixel_size = 0.0035
	label.outline_size = 0
	label.double_sided = false
	body.add_child(label)
	label.position.z = 0.074
	var hit := CollisionShape3D.new()
	hit.name = "Hit"
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.34, 0.16)
	hit.shape = shape
	body.add_child(hit)
	buttons[action] = body
	return body

func _build_upgrade() -> void:
	# Relocate / reuse original controls, so their collision boxes stay aligned.
	$Informatica/Wrong.position = Vector3(1.02, 1.40, 0.78)
	$Informatica/Correct.position = Vector3(2.52, 1.40, 0.78)
	_add_button($Informatica, "LinkPC", "net_link", "COLLEGA PC", Vector3(1.77, 1.00, 0.78), 2.60, Color("145472"))
	$Elettronica/Switch.position = Vector3(1.77, 1.00, 0.78)
	_add_button($Elettronica, "Power", "power", "COLLEGA BATTERIA", Vector3(1.77, 1.40, 0.78), 2.60, Color("8b5a18"))
	# Move graphic color buttons to two stacked rows with final confirmation.
	$Grafica/Style.position = Vector3(0.98, 1.00, 0.78)
	$Grafica/Style/Face.scale.x = 0.53
	var style_shape := BoxShape3D.new()
	style_shape.size = Vector3(1.38, 0.34, 0.16)
	$Grafica/Style/Hit.shape = style_shape
	_add_button($Grafica, "Confirm", "art_confirm", "STAMPA", Vector3(2.52, 1.00, 0.78), 1.34, Color("66468d"))
	$Chimica/AddA.position = Vector3(1.77, 1.40, 0.78)
	$Chimica/AddA/Face.scale.x = 1.96
	$Chimica/AddB.position = Vector3(1.77, 1.00, 0.78)
	$Chimica/AddB/Face.scale.x = 1.96
	for b: StaticBody3D in [$Chimica/AddA, $Chimica/AddB]:
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.58, 0.34, 0.16)
		b.get_node("Hit").shape = shape
	# Two answer buttons occupy the same slots ONLY after the mixing stage.
	_add_button($Chimica, "Acid", "chem_acid", "ACIDO", Vector3(1.05, 1.00, 0.78), 1.32, Color("9b3d65"))
	_add_button($Chimica, "Base", "chem_base", "BASICO", Vector3(2.49, 1.00, 0.78), 1.32, Color("216b9c"))
	# Two wayfinding panels, one for each direction from the center.
	for sign_index in range(2):
		var sign_node := get_node("Welcome/WelcomeSign%d" % sign_index) as Node3D
		var nav := Node3D.new()
		nav.name = "LabNavigation"
		sign_node.add_child(nav)
		nav.position = Vector3(0, -1.40, 0.12)
		for i in range(4):
			var x := -1.46 if i % 2 == 0 else 1.46
			var y := 0.22 if i < 2 else -0.22
			var b := _add_button(nav, "Lab%d" % i, "go_%d" % i, "", Vector3(x, y, 0), 2.72, Color("16394c"))
			nav_buttons.append(b)
			var label := b.get_node("Text") as Label3D
			label.modulate = lab_colors[i]
	packet = MeshInstance3D.new()
	packet.name = "DataPacket"
	var sphere := SphereMesh.new()
	sphere.radius = 0.065
	sphere.height = 0.13
	packet.mesh = sphere
	$Informatica.add_child(packet)
	_paint(packet, Color("d3ff83"))
	packet.hide()
	$Chimica/VialLabel0.text = "CAMPIONE"
	$Chimica/VialLabel1.text = "INDICATORE"
	$Chimica/VialLabel0.pixel_size = 0.0034
	$Chimica/VialLabel1.pixel_size = 0.0034
	$Grafica/PosterFoot.text = "ITI ENRICO MEDI / OPEN DAY"
	$Grafica/PosterFoot.pixel_size = 0.0028
	for sign_index in range(2):
		var sign_node := get_node("Welcome/WelcomeSign%d" % sign_index) as Node3D
		var subtitle := sign_node.get_node("Subtitle") as Label3D
		subtitle.text = "VIA BUONGIOVANNI 84 · SAN GIORGIO A CREMANO"
		subtitle.pixel_size = 0.0033
		var guide := sign_node.get_node("Guide") as Label3D
		guide.text = "BIENNIO COMUNE · QUATTRO INDIRIZZI"
	# Physical collision footprints are built after the exhibit controls.

func _set_button_active(body: StaticBody3D, enabled: bool) -> void:
	body.visible = enabled
	body.collision_layer = 2 if enabled else 0

# The previous version clamped movement to the central corridor. These footprints
# follow the actual visible furniture and partitions, leaving the entrances open.
func _add_obstacle(mesh: MeshInstance3D, blocks_ray: bool = true) -> void:
	if mesh.mesh == null:
		return
	var bounds := mesh.get_aabb()
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				var world := mesh.to_global(Vector3(x, y, z))
				low = low.min(Vector2(world.x, world.z))
				high = high.max(Vector2(world.x, world.z))
	obstacles.append(Rect2(low, high - low).grow(WALK_MARGIN))
	if blocks_ray:
		var blocker := StaticBody3D.new()
		blocker.name = "PhysicalBlocker"
		blocker.collision_layer = 8
		blocker.collision_mask = 0
		mesh.add_child(blocker)
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		var hit := CollisionShape3D.new()
		hit.shape = shape
		blocker.add_child(hit)
		hit.position = bounds.get_center()

func _build_obstacles() -> void:
	for lab_name in lab_names:
		var lab := get_node(lab_name) as Node3D
		for node in lab.get_children():
			if not node is MeshInstance3D:
				continue
			var n := str(node.name)
			if n in ["Desk", "Wall", "ControlPanel", "M5SideL", "M5SideR", "M5FrontL", "M5FrontR", "M5SideCabL", "M5SideCabR", "M5PostL", "M5PostR"] or n.begins_with("StoolSeat") or n.begins_with("TripodLeg") or n.begins_with("Cabinet") and not n.begins_with("CabinetHandle"):
				_add_obstacle(node as MeshInstance3D, n != "ControlPanel")
	for node in $Architecture.get_children():
		if node is MeshInstance3D:
			var n := str(node.name)
			if n.begins_with("Planter") or n.begins_with("M5Bench") and not n.begins_with("M5BenchLeg"):
				_add_obstacle(node as MeshInstance3D)

func _safe_position(target: Vector3) -> Vector3:
	return Vector3(clampf(target.x, -12.50, 12.50), 0.0, clampf(target.z, -10.50, 10.50))

func _can_stand(target: Vector3) -> bool:
	var planar := Vector2(target.x, target.z)
	for rect in obstacles:
		if rect.has_point(planar):
			return false
	return true

func _walk_position(start_pos: Vector3, motion: Vector3) -> Vector3:
	# Axis-separated sliding avoids snagging on furniture corners.
	var result := start_pos
	var parts := maxi(1, int(ceil(motion.length() / 0.12)))
	var step := motion / float(parts)
	for i in range(parts):
		var x := _safe_position(result + Vector3(step.x, 0.0, 0.0))
		if _can_stand(x):
			result = x
		var z := _safe_position(result + Vector3(0.0, 0.0, step.z))
		if _can_stand(z):
			result = z
	return result

func _face_forward(angle: float) -> void:
	if vr:
		var forward := -xr_camera.global_basis.z
		if Vector2(forward.x, forward.z).length() > 0.1:
			var current_yaw := atan2(-forward.x, -forward.z)
			_snap_turn(wrapf(angle - current_yaw, -PI, PI))
	else:
		yaw = angle
		pitch = 0.0
		desktop.rotation.y = yaw
		camera.rotation.x = 0.0

func _go_lab(idx: int) -> void:
	if is_instance_valid(campus):
		campus._set_menu(false)
	if idx < 0 or idx >= 4:
		return
	var lab := get_node(lab_names[idx]) as Node3D
	var dest := lab.to_global(Vector3(1.25, 0, 2.65))
	_teleport(dest)
	# On desktop face the exhibit; in VR use a single discrete rotation.
	if vr:
		var forward := -xr_camera.global_basis.z
		if Vector2(forward.x, forward.z).length() > 0.1:
			var current_yaw := atan2(-forward.x, -forward.z)
			_snap_turn(wrapf(lab.rotation.y - current_yaw, -PI, PI))
	else:
		_face_forward(lab.rotation.y)

func _animate_labs(delta: float) -> void:
	if network_sending:
		packet_time += delta
		var waypoints := [Vector3(-2.8, 1.22, 0.13), Vector3(-0.77, 1.24, 0.45), Vector3(-0.55, 1.45, 0.16), Vector3(-0.77, 1.24, 0.45), Vector3(-1.6, 1.22, 0.19)]
		var u := clampf(packet_time / 1.7 * 4.0, 0.0, 4.0)
		var segment := mini(int(u), 3)
		var start: Vector3 = waypoints[segment]
		var finish: Vector3 = waypoints[segment + 1]
		packet.position = start.lerp(finish, u - float(segment))
		if packet_time >= 1.7:
			network_sending = false
			packet.hide()
			for i in range(2):
				get_node("Informatica/PC%d" % i).text = "ONLINE / OK"
				_fit_label(get_node("Informatica/PC%d" % i), 0.83, 0.16)
			_status("Informatica", "Dati consegnati!\nRete funzionante.", true)
			done["net"] = true
			_button_text("Informatica/LinkPC", "TEST RIUSCITO")
			_progress()
	if chem_time > 0.0:
		chem_time = maxf(0.0, chem_time - delta)
		var col := Color("e35d86") if sample_kind == 1 else Color("428fe6")
		# No bubbles: a pH indicator changes color, not necessarily gas production.
		if chem_time == 0.0:
			_paint($Chimica/Mixture, col)
			_status("Chimica", "Rosa: acido | Blu: basico.\nChe campione hai ottenuto?")
			_set_button_active($Chimica/AddB, false)
			_set_button_active(buttons["chem_acid"], true)
			_set_button_active(buttons["chem_base"], true)
	if circuit_on:
		for i in range(6):
			var trace := get_node("Elettronica/Trace%d" % i) as MeshInstance3D
			_paint(trace, Color("ffe18a") if int(elapsed * 8.0) % 6 == i else Color("c28b35"))

func _execute(action: String) -> void:
	if action.begins_with("go_"):
		_go_lab(int(action.trim_prefix("go_")))
		return
	match action:
		"net_wrong":
			if network_step == 0:
				_status("Informatica", "Riprova: per collegare i PC\nserve uno switch.")
		"net_correct":
			if network_step == 0:
				network_step = 1
				_button_text("Informatica/Correct", "SWITCH OK")
				_status("Informatica", "1/3 Switch scelto.\nOra collega i due PC.")
		"net_link":
			if network_step == 0:
				_status("Informatica", "Prima scegli il dispositivo\nche collega i computer.")
			elif network_step == 1:
				network_step = 2
				$Informatica/NetworkLit.show()
				for i in range(2):
					_paint(get_node("Informatica/Screen%d" % i), Color("16795c"))
					get_node("Informatica/PC%d" % i).text = "COLLEGATO"
					_fit_label(get_node("Informatica/PC%d" % i), 0.83, 0.16)
				_button_text("Informatica/LinkPC", "INVIA DATI")
				_status("Informatica", "2/3 Cavi collegati.\nInvia un pacchetto di dati!")
			elif network_step == 2 and not network_sending and not done["net"]:
				network_sending = true
				packet_time = 0.0
				packet.position = Vector3(-2.8, 1.22, 0.13)
				packet.show()
				_button_text("Informatica/LinkPC", "IN INVIO...")
				_status("Informatica", "3/3 Osserva i dati\nche passano nella rete.")
		"power":
			if not battery_on:
				battery_on = true
				_paint($Elettronica/Battery, Color("e2a839"))
				_button_text("Elettronica/Power", "BATTERIA OK")
				_status("Elettronica", "1/2 Batteria collegata.\nChiudi l'interruttore.")
		"circuit":
			if not battery_on:
				_status("Elettronica", "Prima collega\nla batteria al circuito.")
			else:
				circuit_on = not circuit_on
				$Elettronica/LampLight.visible = circuit_on
				_paint($Elettronica/Bulb, Color("ffdc70") if circuit_on else Color("596b78"), circuit_on)
				_button_text("Elettronica/Switch", "APRI CIRCUITO" if circuit_on else "CHIUDI CIRCUITO")
				if circuit_on:
					done["circuit"] = true
					_status("Elettronica", "2/2 Circuito chiuso!\nLa corrente accende la luce.", true)
				else:
					for i in range(6):
						_paint(get_node("Elettronica/Trace%d" % i), Color("8a6b3b"))
					_status("Elettronica", "Circuito aperto: luce spenta.\nPuoi riaccenderla.", true)
		"art_blue", "art_pink", "art_green":
			var colors := {"art_blue": "285b9d", "art_pink": "a83877", "art_green": "187e60"}
			_paint($Grafica/Poster, Color(colors[action]))
			art_color_set = true
			_art_hint()
		"art_style":
			alternate = not alternate
			art_layout_set = true
			$Grafica/PosterCircle.scale = Vector3(0.62, 1, 0.62) if alternate else Vector3.ONE
			$Grafica/PosterText.text = "CREA IL TUO\nFUTURO" if alternate else "IL FUTURO\nINIZIA QUI"
			_fit_label($Grafica/PosterText, 2.15, 0.49)
			_art_hint()
		"art_confirm":
			if art_color_set and art_layout_set:
				done["art"] = true
				$Grafica/PosterFoot.text = "MEDI / OPEN DAY • APPROVATO"
				_fit_label($Grafica/PosterFoot, 2.15, 0.12)
				_status("Grafica", "Manifesto pronto!\nColore e composizione scelti.", true)
			else:
				_art_hint()
		"chem_a":
			if not has_a:
				has_a = true
				# Random virtual sample, selected once per visitor.
				sample_kind = randi_range(1, 2)
				$Chimica/Liquid0.hide()
				_paint($Chimica/Mixture, Color("d3dce5"))
				_button_text("Chimica/AddA", "CAMPIONE OK")
				_status("Chimica", "1/3 Campione nel becher.\nAggiungi l'indicatore di pH.")
		"chem_b":
			if not has_a:
				_status("Chimica", "Prima versa il campione\nnel becher.")
			elif not has_b:
				has_b = true
				$Chimica/Liquid1.hide()
				chem_time = 1.0
				_paint($Chimica/Mixture, Color("a67ec5"))
				_button_text("Chimica/AddB", "ANALISI IN CORSO")
				_status("Chimica", "2/3 Indicatore aggiunto.\nOsserva il colore...")
		"chem_acid", "chem_base":
			if has_b and chem_time == 0.0 and not done["chem"]:
				var answer := 1 if action == "chem_acid" else 2
				if answer == sample_kind:
					done["chem"] = true
					_set_button_active(buttons["chem_acid"], false)
					_set_button_active(buttons["chem_base"], false)
					_status("Chimica", "3/3 Analisi corretta!\nCampione " + ("acido." if sample_kind == 1 else "basico."), true)
				else:
					_status("Chimica", "Riprova! Osserva il colore.\nRosa: acido | Blu: basico.")
		"center":
			_teleport(Vector3.ZERO)
			_face_forward(0.0)
		"reset":
			_reset_exhibits()
			_teleport(Vector3.ZERO)
			_face_forward(0.0)
	_progress()

func _art_hint() -> void:
	if done["art"]:
		_status("Grafica", "Manifesto completato!\nPuoi ancora personalizzarlo.", true)
		return
	if art_color_set and art_layout_set:
		_status("Grafica", "2/3 Ottimo! Ora premi\nSTAMPA per confermare.")
	elif art_color_set:
		_status("Grafica", "1/3 Colore scelto.\nProva una composizione.")
	else:
		_status("Grafica", "Composizione scelta.\nSeleziona anche un colore.")

func _reset_exhibits() -> void:
	if is_instance_valid(campus):
		campus.reset()
	click_pending = false
	xr_clicks.clear()
	tap_cooldown = 0.0
	if is_instance_valid(hovered):
		hovered.get_node("Text").outline_size = 0
	hovered = null
	for key in done.keys():
		done[key] = false
	network_step = 0
	network_sending = false
	packet_time = 0.0
	packet.hide()
	battery_on = false
	circuit_on = false
	has_a = false
	has_b = false
	chem_time = 0.0
	sample_kind = 0
	alternate = false
	art_color_set = false
	art_layout_set = false
	$Informatica/NetworkLit.hide()
	for i in range(2):
		get_node("Informatica/Screen%d" % i).material_override = code_screen_material
		get_node("Informatica/PC%d" % i).text = "PC 0%d" % (i + 1)
		_fit_label(get_node("Informatica/PC%d" % i), 0.83, 0.16)
	_button_text("Informatica/Correct", "SWITCH")
	_button_text("Informatica/LinkPC", "COLLEGA PC")
	$Elettronica/LampLight.hide()
	_paint($Elettronica/Bulb, Color("596b78"), false)
	_paint($Elettronica/Battery, Color("566a79"))
	for i in range(6):
		_paint(get_node("Elettronica/Trace%d" % i), Color("8a6b3b"))
	_button_text("Elettronica/Power", "COLLEGA BATTERIA")
	_button_text("Elettronica/Switch", "CHIUDI CIRCUITO")
	_paint($Grafica/Poster, Color("285b9d"))
	$Grafica/PosterText.text = "IL FUTURO\nINIZIA QUI"
	$Grafica/PosterFoot.text = "ITI ENRICO MEDI / OPEN DAY"
	$Grafica/PosterCircle.scale = Vector3.ONE
	_fit_label($Grafica/PosterText, 2.15, 0.49)
	_fit_label($Grafica/PosterFoot, 2.15, 0.12)
	$Chimica/Liquid0.show()
	$Chimica/Liquid1.show()
	$Chimica/Bubbles.hide()
	_paint($Chimica/Mixture, Color("566f81"))
	_set_button_active($Chimica/AddA, true)
	_set_button_active($Chimica/AddB, true)
	_set_button_active(buttons["chem_acid"], false)
	_set_button_active(buttons["chem_base"], false)
	_button_text("Chimica/AddA", "VERSA CAMPIONE")
	_button_text("Chimica/AddB", "AGGIUNGI INDICATORE")
	_button_text("Grafica/Style", "STILE")
	_status("Informatica", "Scegli cosa collega\ni computer in rete.")
	_status("Elettronica", "Collega la batteria, poi\nchiudi il circuito.")
	_status("Grafica", "Scegli colore e stile,\npoi stampa il manifesto.")
	_status("Chimica", "Versa un campione\ne analizzalo con un indicatore.")
	_progress()


# Screen alignment: center each caption and measure actual rendered glyphs.
func _fit_label(label: Label3D, max_width: float, max_height: float) -> void:
	if not label.has_meta("original_pixel_size"):
		label.set_meta("original_pixel_size", label.pixel_size)
	var face_font: Font = label.font if label.font != null else ThemeDB.fallback_font
	if face_font == null:
		return
	var lines := label.text.split("\n")
	var widest := 1.0
	for line in lines:
		widest = maxf(widest, face_font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x)
	var height := maxf(1.0, face_font.get_height(label.font_size) * lines.size() + label.line_spacing * maxi(0, lines.size() - 1))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.pixel_size = minf(float(label.get_meta("original_pixel_size")), minf(max_width / widest, max_height / height))

func _fit_button(body: StaticBody3D) -> void:
	if body == null or not body.has_node("Face") or not body.has_node("Text"):
		return
	var face := body.get_node("Face") as MeshInstance3D
	var label := body.get_node("Text") as Label3D
	var bounds := face.get_aabb()
	label.position.x = face.position.x
	label.position.y = face.position.y
	label.position.z = face.position.z + bounds.end.z * absf(face.scale.z) + 0.014
	_fit_label(label, bounds.size.x * absf(face.scale.x) * 0.88, bounds.size.y * absf(face.scale.y) * 0.72)

func _fit_all_labels() -> void:
	for node in find_children("*", "StaticBody3D", true, false):
		_fit_button(node as StaticBody3D)
	for lab_name in lab_names:
		var lab := get_node(lab_name)
		_fit_label(lab.get_node("TaskLabel"), 2.72, 0.20)
		_fit_label(lab.get_node("Status"), 2.72, 0.32)
		_fit_label(lab.get_node("CampusProgress"), 2.72, 0.17)
		_fit_label(lab.get_node("M5TaskBadgeText"), 2.15, 0.30)
		_fit_label(lab.get_node("M5Entrance"), 3.0, 0.30)
	for i in range(2):
		_fit_label(get_node("Informatica/PC%d" % i), 0.83, 0.16)
		var sign_node := get_node("Welcome/WelcomeSign%d" % i)
		_fit_label(sign_node.get_node("Title"), 5.5, 0.29)
		_fit_label(sign_node.get_node("Subtitle"), 5.5, 0.24)
		_fit_label(sign_node.get_node("Progress"), 5.5, 0.20)
		_fit_label(sign_node.get_node("Guide"), 5.5, 0.19)
	_fit_label($Grafica/PosterText, 2.15, 0.49)
	_fit_label($Grafica/PosterFoot, 2.15, 0.12)
	_fit_label($Chimica/VialLabel0, 0.67, 0.16)
	_fit_label($Chimica/VialLabel1, 0.67, 0.16)
	_fit_label($Informatica/SwitchLabel, 0.75, 0.11)
	_fit_label($ResetStation/Title, 2.48, 0.23)
	_fit_label($ResetStation/Help, 2.48, 0.17)
	for node in $Architecture.get_children():
		if node is Label3D:
			if str(node.name).begins_with("SchoolName"):
				_fit_label(node, 3.15, 0.32)
			elif str(node.name).begins_with("SchoolTag"):
				_fit_label(node, 3.15, 0.16)
			elif str(node.name).begins_with("M5NoticeTitle"):
				_fit_label(node, 1.16, 0.18)
