class_name FolkModels
extends RefCounted
## Nell, who lives in Washing Cove, and Ines, who listens to the caves.


## Rolled sleeves, a red scarf over her hair, and a blue apron with a pocket full of pegs.
static func nell(look: Look) -> PersonModel:
	var p := PersonModel.new()
	var dress := Color("e9dcc0")
	var apron := Color("4b7f9c")
	var red := Color("d2513f")
	var hair := Color("c98a4e")
	var m := MeshKit.new(41)
	ClothesModels._cone(m, 0.98, 0.34, 0.17, 0.35, func(u: float, v: float, _p: Vector3) -> Color:
		return apron if sin(u * TAU) > 0.15 and v > 0.25 else dress.darkened(0.10 * float(sin(v * 40.0) > 0.4)))
	m.box(Vector3(0.0, 0.60, 0.285), Vector3(0.24, 0.13, 0.05), apron.lightened(0.14), Vector3(-0.22, 0, 0))
	for i in 3:
		m.box(Vector3(-0.06 + i * 0.06, 0.69, 0.275), Vector3(0.024, 0.09, 0.024), Color("e8cf9c"), Vector3(0, 0, 0.12 * (i - 1)))
	m.glow = -2.62
	m.ball(Vector3(0, 1.24, 0), Vector3(0.315, 0.30, 0.29), ClothesModels.SKIN, 18, 13)
	m.ball(Vector3(0, 1.30, -0.075), Vector3(0.35, 0.33, 0.30), hair, 16, 11)
	for i in 5:
		m.ball(Vector3((i - 2) * 0.115, 1.435 - 0.024 * absf(i - 2), 0.215 - 0.03 * absf(i - 2)), Vector3(0.085, 0.07, 0.06), hair, 8, 6)
	ClothesModels.eyes(m)
	m.glow = 0.0
	var h := MeshKit.new(42)
	h.ball(Vector3(0, -0.02, -0.03), Vector3(0.375, 0.22, 0.345), func(u: float, v: float, _p: Vector3) -> Color:
		return Color("f7efdf") if sin(u * TAU * 5.0) * sin(v * PI * 6.0) > 0.72 else red, 22, 14)
	for s: float in [-1.0, 1.0]:
		h.ball(Vector3(s * 0.085, 0.215, 0.05), Vector3(0.095, 0.055, 0.05), red, 9, 6)
	h.ball(Vector3(0, 0.205, 0.06), Vector3(0.045, 0.045, 0.045), red.darkened(0.12), 8, 6)
	p._put_together(look, m.mesh(), h.mesh(), func(s: float) -> Mesh:
		var q := MeshKit.new(43)
		if s == 0.0:
			ClothesModels._leg(q, Color("6d7f86"))
		else:
			ClothesModels._arm(q, dress, s, true)
		return q.mesh())
	return p


## A long green coat, large round glasses and short dark hair. The notebook goes everywhere with her.
static func ines(look: Look) -> PersonModel:
	var p := PersonModel.new()
	var coat := Color("5f7d4e")
	var hair := Color("3d3238")
	var brass := Color("d9ab4a")
	var m := MeshKit.new(44)
	ClothesModels._cone(m, 0.98, 0.28, 0.17, 0.33, coat)
	for i in 3:
		m.ball(Vector3(0, 0.84 - i * 0.16, 0.215 + i * 0.030), 0.025, brass, 8, 6)
	m.ball(Vector3(0, 1.02, 0.02), Vector3(0.21, 0.075, 0.20), Color("e2b154"), 14, 7, 0.05)
	m.glow = -2.62
	m.ball(Vector3(0, 1.24, 0), Vector3(0.315, 0.30, 0.29), ClothesModels.SKIN, 18, 13)
	m.ball(Vector3(0, 1.29, -0.075), Vector3(0.365, 0.35, 0.30), hair, 16, 11)
	for s: float in [-1.0, 1.0]:
		m.ball(Vector3(s * 0.29, 1.17, 0.02), Vector3(0.09, 0.17, 0.15), hair, 10, 8)
	for i in 5:
		m.ball(Vector3((i - 2) * 0.115, 1.43 - 0.012 * absf(i - 2), 0.215 - 0.03 * absf(i - 2)), Vector3(0.085, 0.08, 0.06), hair, 8, 6)
	ClothesModels.eyes(m)
	for s: float in [-1.0, 1.0]:  # Glasses.
		var ring := []
		for i in 13:
			var a := i * TAU / 12.0
			ring.append(Vector3(s * 0.115 + cos(a) * 0.082, 1.235 + sin(a) * 0.082, 0.312 - 0.03 * absf(cos(a) * s + 0.4)))
		var thick := []
		thick.resize(13)
		thick.fill(0.010)
		m.tube(ring, thick, brass, 5, 24)
	m.stick(Vector3(-0.035, 1.245, 0.306), Vector3(0.035, 1.245, 0.306), 0.009, brass, 5)
	m.glow = 0.0
	var h := MeshKit.new(45)  # A pencil kept in her hair, which is where the hat would be.
	h.stick(Vector3(-0.30, 0.02, -0.02), Vector3(0.28, 0.17, -0.08), 0.017, Color("e9b44c"), 6)
	h.stick(Vector3(0.28, 0.17, -0.08), Vector3(0.315, 0.179, -0.084), 0.015, Color("3d3238"), 6)
	p._put_together(look, m.mesh(), h.mesh(), func(s: float) -> Mesh:
		var q := MeshKit.new(46)
		if s == 0.0:
			ClothesModels._leg(q, Color("4c4a52"))
		else:
			ClothesModels._arm(q, coat, s, true)
		return q.mesh())
	var book := MeshKit.new(47)
	book.box(Vector3(0, 0, 0), Vector3(0.23, 0.028, 0.17), Color("8c4f42"), Vector3.ZERO, 0.003)
	book.box(Vector3(0, 0.020, 0), Vector3(0.215, 0.020, 0.155), Color("f7efdf"), Vector3.ZERO, 0.002)
	for i in 4:
		for s: float in [-1.0, 1.0]:
			book.box(Vector3(s * 0.052, 0.032, -0.05 + i * 0.032), Vector3(0.075, 0.003, 0.007), Color("7f8a98"), Vector3.ZERO, 0.0)
	var node := look.put(book, p, Vector3(0.0, 0.72, 0.42))
	node.name = "book"
	node.rotation.x = 0.55
	return p
