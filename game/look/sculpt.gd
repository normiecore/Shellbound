class_name Sculpt
extends RefCounted
## Models sculpted in code by tools/kiln/sculpt.py. Metres, foot at the origin, front +z.


## The model, or null until there is one. NAME_far is the same thing: a mesh carries its own simpler copies.
static func mesh(id: String) -> Mesh:
	id = id.trim_suffix("_far")
	return Better.named(id) if ResourceLoader.exists("%s/%s.res" % [Better.FOLDER, id]) else null
