class_name LumpModels
extends RefCounted
## The lump that the sea brings, with barnacles all over it. See core/sea_finds.gd.

static var _ashore: ArrayMesh


## As it lies at the water's edge, about half a metre across. It stands on 0.
static func ashore() -> ArrayMesh:
	if _ashore == null:
		var m := MeshKit.new(3)
		m.ball(Vector3(0, 0.20, 0), Vector3(0.25, 0.22, 0.23), Color("7a5a40"), 14, 9)
		_ashore = m.mesh()
	return _ashore
