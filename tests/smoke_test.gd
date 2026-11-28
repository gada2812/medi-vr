extends SceneTree
## Run: godot --headless --path . --script res://tests/smoke_test.gd
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + label)
	else:
		print("OK: " + label)

func _run() -> void:
	var packed := load("res://MediVR.tscn") as PackedScene
	if packed == null:
		printerr("FAIL: scene not loaded")
		quit(1)
		return
	var game = packed.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame
	var menu = game.campus.menu
	var menu_button_count := 0
	for child in menu.get_children():
		if child is StaticBody3D:
			menu_button_count += 1
			var hit := child.get_node_or_null("Hit") as CollisionShape3D
			var face := child.get_node_or_null("Face") as MeshInstance3D
			check(hit != null and hit.shape is BoxShape3D and face != null and face.mesh is BoxMesh, "passport collider " + str(child.name))
			if hit != null and hit.shape is BoxShape3D and face != null and face.mesh is BoxMesh:
				check((hit.shape as BoxShape3D).size.is_equal_approx((face.mesh as BoxMesh).size + Vector3(0, 0, 0.016)), "passport collider dimensions " + str(child.name))
	check(menu_button_count == 7, "seven passport buttons")
	game.campus._set_menu(true)
	for child in menu.get_children():
		if child is StaticBody3D:
			check(child.collision_layer == 2, "passport button active " + str(child.name))
	game.campus._set_menu(false)
	for child in menu.get_children():
		if child is StaticBody3D:
			check(child.collision_layer == 0, "passport button hidden " + str(child.name))
	check(game._count() == 0, "initial progress")
	check(game.desktop.position == Vector3.ZERO, "central spawn")
	check(game._safe_position(Vector3(30, 0, 30)) == Vector3(12.5, 0, 10.5), "expanded room bounds")
	for lab_name in game.lab_names:
		var lab = game.get_node(lab_name)
		var outside: Vector3 = lab.to_global(Vector3(0, 0, 5.3))
		var inside: Vector3 = lab.to_global(Vector3(0, 0, 2.6))
		var reached: Vector3 = game._walk_position(outside, inside - outside)
		check(reached.distance_to(inside) < 0.02, "walk through entrance " + lab_name)
		check(not game._can_stand(lab.to_global(Vector3(4.23, 0, 2.0))), "side wall collision " + lab_name)
		check(not game._can_stand(lab.to_global(Vector3(-1.72, 0, 0.12))), "desk collision " + lab_name)
		check(game._can_stand(lab.to_global(Vector3(1.25, 0, 2.65))), "safe lab teleport " + lab_name)
	game._execute("net_link")
	check(game.network_step == 0, "network rejects incorrect order")
	game._execute("net_correct")
	game._execute("net_link")
	game._execute("net_link")
	check(game.network_sending and not game.done["net"], "packet sending")
	game._animate_labs(1.8)
	check(game.done["net"] and game._count() == 1, "network complete")
	game._execute("circuit")
	check(not game.circuit_on, "circuit requires battery")
	game._execute("power")
	game._execute("circuit")
	check(game.circuit_on and game.done["circuit"], "circuit complete")
	game._execute("circuit")
	check(not game.circuit_on and game.done["circuit"], "progress stays after switch off")
	game._execute("art_confirm")
	check(not game.done["art"], "art requires design choices")
	game._execute("art_blue")
	game._execute("art_style")
	game._execute("art_confirm")
	check(game.done["art"], "art complete")
	game._execute("chem_b")
	check(not game.has_b, "chem requires sample")
	game._execute("chem_a")
	game._execute("chem_b")
	game._animate_labs(1.1)
	check(game.buttons["chem_acid"].collision_layer == 2, "chem choices active")
	game._execute("chem_base" if game.sample_kind == 1 else "chem_acid")
	check(not game.done["chem"], "chem incorrect answer")
	game._execute("chem_acid" if game.sample_kind == 1 else "chem_base")
	check(game._count() == 4, "all four completed")
	for i in range(4):
		game._go_lab(i)
		check(absf(game.desktop.position.z) > 2.5, "lab navigation %d" % i)
	game._execute("reset")
	check(game._count() == 0 and game.desktop.position == Vector3.ZERO, "reset and spawn")
	check(game.buttons["chem_acid"].collision_layer == 0, "reset hides chemistry answer collision")
	check(not game.network_sending and not game.circuit_on, "reset animations")
	game.campus.pick("cable", null)
	check(game.campus.held == "cable", "virtual cable picked")
	game.campus.action("socket_net", null)
	check(game.network_step == 2 and game.campus.held == "", "cable connected")
	game.campus.action("socket_net", null)
	game._animate_labs(1.8)
	check(game.done["net"], "physical network path")
	game.campus.pick("battery", null)
	game.campus.action("socket_power", null)
	game.campus.action("physical_circuit", null)
	check(game.done["circuit"], "physical circuit path")
	game.campus.pick("sample", null)
	game.campus.action("socket_chem", null)
	game.campus.pick("indicator", null)
	game.campus.action("socket_chem", null)
	check(game.has_a and game.has_b, "physical chemistry path")
	game._execute("reset")
	check(game.campus.held == "" and not game.campus.paper.visible, "new visitor cleans props")
	quit(0 if failures == 0 else 1)
