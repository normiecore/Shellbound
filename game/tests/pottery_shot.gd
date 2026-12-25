extends "res://tests/home_base.gd"
## The kinds of pottery standing in a garden, for looking at. As the other pictures: a folder after `--` and a real display.


func play() -> void:
	main.light_override = OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day"
	var groups := {"japan": [["tobikanna", "pot"], ["nagashi", "bowl"], ["takokarakusa", "pot"]], "china": [["longquan", "bowl"], ["jun", "pot"], ["longquan", "pot"]],
		"aztec": [["aztec", "pot"], ["aztec", "bowl"]], "persia": [["kashan", "bowl"], ["kashan", "pot"]]}
	main.hud.visible = false
	main.person.visible = false
	root.size = Vector2i(1000, 640)
	var camera: Camera3D = main.view
	for group: String in groups:
		main.process_mode = Node.PROCESS_MODE_INHERIT
		sim.state.home.items = []
		for i in groups[group].size():
			var it := put("clay_pot" if groups[group][i][1] == "pot" else "clay_bowl", Vector2i(1 + i, 2))
			it.look = {"rings": Pottery.form(groups[group][i][1]), "glaze": "white", "bands": [], "ware": groups[group][i][0]}
		main.home.refresh()
		await wait(1.0)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		var nodes: Array = sim.state.home.items.map(func(i: Dictionary) -> Node3D: return main.home.things[int(i.uid)])
		var middle: Vector3 = nodes.reduce(func(sum: Vector3, n: Node3D) -> Vector3: return sum + n.global_position / nodes.size(), Vector3.ZERO)
		var by: Basis = nodes[0].get_parent().global_basis.orthonormalized()
		camera.fov = 21.0
		camera.look_at_from_position(middle + by.z * 4.6 + by.x * 0.5 + Vector3(0, 2.5, 0), middle + Vector3(0, 0.12, 0))
		for i in 4:
			await process_frame
		await picture(group)
