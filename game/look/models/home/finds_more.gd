extends RefCounted
## The rest of what the sea brings. See finds.gd, which hands them over.


static func draw(m: MeshKit, id: String, _of: Dictionary) -> void:
	m.ball(Vector3(0, 0.15, 0), 0.15, Color("d9a441") if id != "washed_lamp" else Color("3f6fb0"), 12, 8)
