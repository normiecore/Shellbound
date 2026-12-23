class_name PaintingModels
extends RefCounted
## Paintings (core/paintings.gd) as things to hang up: a small mosaic of glazed dabs, no two quite square.

static var _made := {}
static var _first := ""


## Facing +z about its middle. Small ones are made of fewer, larger dabs. `painting` may be {}, for the first picture.
static func mesh(painting: Dictionary, width: float, height: float, sways := 0.0) -> ArrayMesh:
	var from := painting if painting.has("dabs") else {"w": Paintings.WIDE, "h": Paintings.HIGH, "dabs": first_dabs()}
	var key := "%s %.3f %.3f %.3f" % [from.dabs, width, height, sways]
	if not _made.has(key):
		if _made.size() > 60:
			_made.clear()
		var m := MeshKit.new(3)
		m.sway = sways
		draw(m, from, width, height)
		# Every painting is its own, so there is no improved copy to look for.
		var seen: Variant = MeshKit.seen
		MeshKit.seen = null
		_made[key] = m.mesh()
		MeshKit.seen = seen
	return _made[key]


static func draw(m: MeshKit, painting: Dictionary, width: float, height: float) -> void:
	var w := int(painting.w)
	var h := int(painting.h)
	var colors := Paintings.colours(painting)
	if width < 0.5:  # Too far away for so many.
		var small := Paintings.picture(painting)
		small.resize(16, 12, Image.INTERPOLATE_BILINEAR)
		w = 16
		h = 12
		colors = PackedColorArray()
		for i in w * h:
			colors.append(small.get_pixel(i % w, i / w))
	m.glow = -1.75
	var spots := PackedVector3Array()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for y in h + 1:
		for x in w + 1:
			var off := Vector2(r.randf_range(-0.16, 0.16) * float(x > 0 and x < w), r.randf_range(-0.16, 0.16) * float(y > 0 and y < h))
			spots.append(Vector3(((x + off.x) / w - 0.5) * width, (0.5 - (y + off.y) / h) * height, 0))
	for y in h:
		for x in w:
			var k := m.points.size()
			var lean := Vector3(r.randf_range(-0.16, 0.16), r.randf_range(-0.10, 0.22), 1).normalized()  # Each catches the light its own way.
			var c := colors[y * w + x].lightened(0.04)
			for at: Vector3 in [spots[y * (w + 1) + x], spots[y * (w + 1) + x + 1], spots[(y + 1) * (w + 1) + x + 1], spots[(y + 1) * (w + 1) + x]]:
				m._point(at, lean, m.vary(c, 0.012), m.sway)
			m.indices.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	m.glow = 0.0


## The picture a frame comes with: a headland, the sea, and somebody large going by with a house on.
static func first_dabs() -> String:
	if _first == "":
		var image := Image.create_empty(96, 72, false, Image.FORMAT_RGB8)
		for y in 72:
			for x in 96:
				var p := Vector2(x / 96.0, y / 72.0)
				var c := Color("f7c98e").lerp(Color("e9857a"), 1.0 - p.y * 1.9) if p.y < 0.5 else Color("3f8fa6").lerp(Color("1f5578"), (p.y - 0.5) * 2.2)
				if p.y < 0.5 and p.distance_to(Vector2(0.27, 0.36)) < 0.10:
					c = Color("fff0b8")
				if p.y >= 0.5 and p.y < 0.86 and absf(p.x - 0.27) < 0.05 + 0.03 * sin(p.y * 90.0):
					c = Color("f9d9a0")
				if p.y > 0.86 - 0.05 * sin(p.x * 4.0):
					c = Color("f0d9a4")
				var shell := (p - Vector2(0.67, 0.44)) / Vector2(0.20, 0.23)
				if shell.length() < 1.0 and p.y < 0.60:
					c = Color("c4583f").lerp(Color("f3dcae"), 0.7 * float(fposmod(shell.length() * 3.0 + shell.angle() * 0.16, 1.0) > 0.62))
				if absf(p.x - 0.67) < 0.15 and p.y > 0.185 and p.y < 0.26:
					c = Color("6f9f4a")
				if absf(p.x - 0.64) < 0.03 and p.y > 0.10 and p.y < 0.20:
					c = Color("fbf0d8")
				if p.y > 0.58 and p.y < 0.68 and absf(p.x - 0.67) < 0.26:
					c = Color("d9764a")
				image.set_pixel(x, y, c)
		_first = Paintings.dabs_of(image)
	return _first
