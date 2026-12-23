class_name FolkRig
extends Rig
## The joints of somebody met ashore. They have a head of their own instead of the one HeadModels makes, and a joint more
## for each thing they carry, which stays part of the one drawing.

var head := []  ## [mesh, joint name]: the face, the hair and the brows, in place of the usual ones.
var things := {}  ## Joint name to the mesh of a thing they carry, drawn round its own middle.


func wear(parts: Array) -> void:
	var crown := Transform3D.IDENTITY
	var mine := []
	for part: Array in parts:
		if head.is_empty() or part[1] not in ["head", "top", "tail", "brows", "eyes", "shut", "smile", "mouth"]:
			mine.append(part)
		else:
			crown = part[-1]
	for part: Array in head:
		mine.append([part[0], part[1], crown])
	for called: String in things:
		if not names.has(called):
			joint(called)
		mine.append([things[called], called])
	super(mine)
