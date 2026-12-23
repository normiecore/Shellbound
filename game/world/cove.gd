class_name Cove
extends RefCounted
## What is in Washing Cove beside its houses: Nell, her only boat and who has moved into it, the gull and the socks.
## Shore calls these when it puts out who is there, and every frame.

const BOAT := Vector3(5.7, 0.0, 4.5)  ## Pulled up on the sand.
const JETTY_NEST := Vector3(-1.55, 0.10, 5.1)  ## In the dry, beside the first posts of the jetty.
const SOCKS := [Color("d9694a"), Color("e9b44c"), Color("6fa0a8"), Color("b98fc4"), Color("7fa35a"), Color("f7f1e4")]


## Where Nell is today. If the boat is a nursery she walks, and is found on Long Sand every third visit.
static func nell_place(sim: Sim) -> String:
	if sim.state.choices.get("c_boat", "") == "leave" and int(sim.state.visit.number) % 3 == 1 and not sim.has_just_chosen("c_boat"):
		return "long_sand"
	return "washing_cove"


static func life(s: Shore, sim: Sim) -> void:
	if not sim.content.people.has("nell"):
		return
	if nell_place(sim) == s.place:
		var nell := FolkModels.nell(s._look)
		s.add_child(nell)
		nell.position = s.at(s.spot("nell"))
		nell.rotation.y = PI - 0.5
		s.people.nell = nell
	if s.place != "washing_cove":
		return
	s._add_animal("gull", BirdModels.gull(s._look))
	s.animals.gull.position = Vector3(1.10, 1.10, 5.5)
	s.animals.gull.scale = Vector3.ONE * 1.25
	_nest(s, sim)
	_socks(s, sim)


static func _nest(s: Shore, sim: Sim) -> void:
	if s.extras.has("nest"):
		s.extras.nest.queue_free()
	var nest := Node3D.new()
	s.add_child(nest)
	s.extras.nest = nest
	var chosen: String = sim.state.choices.get("c_boat", "")
	var under := chosen == "move"
	nest.position = JETTY_NEST if under else s.at(Vector2i(13, 12)) + Vector3(0.2, 0.46, 0)
	nest.rotation.y = 0.4 if under else 0.7
	var m := MeshKit.new(51)
	for i in 34:
		var a := i * 2.4
		var r := 0.26 + 0.05 * sin(i * 1.7)
		var p := Vector3(cos(a) * r, 0.05 + 0.02 * (i % 4), sin(a) * r)
		m.stick(p + Vector3(-sin(a), 0.1, cos(a)) * 0.16, p + Vector3(sin(a), 0.0, -cos(a)) * 0.16, 0.014, m.vary(Color("bfa878"), 0.07), 4)
	m.ball(Vector3(0, 0.03, 0), Vector3(0.27, 0.05, 0.27), Color("8f7d56"), 12, 5)
	if chosen == "":
		for x: float in [-0.17, 0.0]:
			m.ball(Vector3(x, 0.09, 0.19), Vector3(0.05, 0.06, 0.05), Color("f6efe0"), 9, 7)
	s._look.put(m, nest)
	var mother := BirdModels.penguin(s._look)
	nest.add_child(mother)
	mother.name = "mother"
	mother.position = Vector3(0.02, 0.05, -0.05)
	if chosen != "":
		for i in 2:
			var chick := BirdModels.penguin(s._look, true)
			nest.add_child(chick)
			chick.name = "chick_%d" % i
			chick.scale = Vector3.ONE * 0.62
			chick.position = Vector3(-0.19 + 0.34 * i, 0.05, 0.20)
			chick.rotation.y = 0.5 - 0.9 * i


## One more each time you come.
static func sock_count(sim: Sim) -> int:
	return clampi(int(sim.state.places.get("washing_cove", {}).get("visits", 0)), 1, 6)


static func _socks(s: Shore, sim: Sim) -> void:
	if s.extras.has("socks"):
		s.extras.socks.queue_free()
	var m := MeshKit.new(52)
	var a := s.at(Vector2i(4, 8)) + Vector3(0, 1.8, 0)
	var b := s.at(Vector2i(8, 8)) + Vector3(0, 2.0, 0)
	var taken := int(Tales.of(sim).sock != "")
	for i in sock_count(sim) - taken:
		var t: float = [0.245, 0.385, 0.615, 0.77, 0.93, 0.045][i]
		sock(m, a.lerp(b, t) - Vector3(0, 0.8 * t * (1.0 - t), 0), SOCKS[(i + taken) % SOCKS.size()])
	s.extras.socks = s._look.put(m, s)


## A striped sock hanging by its toe from `p`.
static func sock(m: MeshKit, p: Vector3, c: Color, size := 1.0) -> void:
	m.tube([p + Vector3(0.0, 0.01, 0), p + Vector3(0.0, -0.10, 0) * size, p + Vector3(0.0, -0.20, 0.01) * size, p + Vector3(0.0, -0.27, 0.05) * size, p + Vector3(0.0, -0.30, 0.13) * size],
		[0.050 * size, 0.054 * size, 0.052 * size, 0.055 * size, 0.040 * size], func(_u: float, v: float, _p: Vector3) -> Color:
			return c if sin(v * 26.0) > -0.2 else Color("f7f1e4"), 9, 14)
	m.box(p + Vector3(0, 0.02, 0), Vector3(0.025, 0.09, 0.035), Color("e8cf9c"))


static func animate(s: Shore, time: float, _dt: float, watcher: Vector3) -> void:
	if s.people.has("nell"):
		var nell: PersonModel = s.people.nell
		var way := watcher - nell.position
		var near := Vector2(way.x, way.z).length() < 3.0
		nell.rotation.y = lerp_angle(nell.rotation.y, atan2(way.x, way.z) if near else PI - 0.5, 0.06)
		nell._limbs[2].rotation.z = 0.35
		nell._limbs[3].rotation = Vector3(-2.6, 0, 0.35 * sin(time * 7.0)) if near and sin(time * 0.5) > 0.6 else Vector3(0, 0, -0.35)  # A wave.
	if s.animals.has("gull"):
		var gull: Node3D = s.animals.gull
		BirdModels.idle(gull, time, s._look.night < 0.5, 0.39)
		gull.rotation.y = lerp_angle(gull.rotation.y, atan2(watcher.x - gull.position.x, watcher.z - gull.position.z) if watcher.distance_to(gull.position) < 5.0 else 0.6, 0.05)
	if s.extras.has("nest"):
		for bird: Node3D in s.extras.nest.get_children():
			if bird.has_node("head"):
				var chick := bird.name.begins_with("chick")
				BirdModels.idle(bird, time * (1.6 if chick else 1.0) + bird.get_index(), chick or s._look.night > 0.3)
				if chick:
					bird.position.y = 0.05 + 0.03 * maxf(0.0, sin(time * 5.0 + bird.get_index() * 2.0)) * float(sin(time * 0.7) > 0.3)
