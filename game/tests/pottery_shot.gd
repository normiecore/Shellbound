extends "res://tests/home_base.gd"
## A pot, a bowl and a plate of each ware standing in a garden, for looking at. ID=jun,aztec for only those. As the other pictures: a folder after `--` and a real display.


func play() -> void:
	main.light_override = OS.get_environment("LIGHT") if OS.has_environment("LIGHT") else "day"
	var groups := {}
	for id: String in OS.get_environment("ID").split(",") if OS.has_environment("ID") else Wares.all().keys():
		groups[id] = ["pot", "bowl", "plate"].map(func(what: String) -> Array: return [id, what])
	main.hud.visible = false
	main.person.visible = false
	root.size = Vector2i(1000, 640)
	var camera: Camera3D = main.view
	for group: String in groups:
		main.process_mode = Node.PROCESS_MODE_INHERIT
		sim.state.home.items = []
		for i in groups[group].size():
			var it := put("clay_" + groups[group][i][1], Vector2i(1 + i, 2))
			it.look = {"rings": Pottery.form(groups[group][i][1], Wares.kind_of(groups[group][i][0])), "glaze": "white", "bands": [], "ware": groups[group][i][0]}
		main.home.refresh()
		await wait(1.0)
		main.process_mode = Node.PROCESS_MODE_DISABLED
		var nodes: Array = sim.state.home.items.map(func(i: Dictionary) -> Node3D: return main.home.things[int(i.uid)])
		var middle: Vector3 = nodes.reduce(func(sum: Vector3, n: Node3D) -> Vector3: return sum + n.global_position / nodes.size(), Vector3.ZERO)
		for n: Node3D in nodes:  # Closer than things stand in a garden, to see more of them.
			n.global_position = middle + (n.global_position - middle) * 0.62
		var by: Basis = nodes[0].get_parent().global_basis.orthonormalized()
		camera.fov = 13.5
		camera.look_at_from_position(middle + by.z * 4.6 + by.x * 0.5 + Vector3(0, 2.5, 0), middle + Vector3(0, 0.20, 0))
		for i in 4:
			await process_frame
		await picture(group)
