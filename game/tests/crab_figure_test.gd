extends SceneTree
## Every small crab in every pose and habit, at every age and in both big shells: nothing of it goes through its own shell,
## no claw through an eye or the face, nothing into the ground, no foot slides, and one is never drawn with too much.
##   godot --headless --path game -s res://tests/crab_figure_test.gd [KIND] [POSE]

const POSES := ["", "nap", "heap", "hide", "peep", "shy", "dig", "lean", "tip", "sway", "peer", "point", "proud", "count", "try", "copy", "play", "dance", "held", "wait", "glint",
	"back", "eat", "greet", "finger", "offer", "admire", "grow", "climb", "slide"]
var bad := {}
var look: Look


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	look = Look.new()
	root.add_child(look)
	var args := OS.get_cmdline_user_args()
	var most := 0
	for kind: String in SmallCrabModels.KINDS:
		if args.size() > 0 and args[0] not in [kind, "all"]:
			continue
		for form: Array in [["little", ""], ["grown", ""], ["grand", "smooth"], ["grand", "ridged"]]:
			var p := SmallCrabFigure.new()
			root.add_child(p)
			p.dress(look, kind, form[0], form[1], 0, Color.PINK, ["button", "fern", "star", "petal"] if form[0] == "grand" else [])
			var drawn: int = p.mesh.surface_get_array_index_len(0) / 3
			most = maxi(most, drawn)
			if drawn > 2000:
				_note("too much to draw", drawn, "%s %s" % [kind, form])
			var shell: TriangleMesh = SmallCrabModels.shell_mesh(kind, form[0], form[1], 0, Color.PINK).generate_triangle_mesh()
			var all: Array = POSES + SmallCrabFigure.LASTS.keys() + ["joy", "walk"]
			for what: String in all:
				if args.size() > 1 and what != args[1]:
					continue
				_try(p, what, shell, kind, form[0])
			p.queue_free()
	_feet_stay()
	var lines := bad.keys()
	lines.sort_custom(func(a: String, b: String) -> bool: return bad[a][0] > bad[b][0])
	for what: String in lines:
		printerr("FAILED: %s, by %.3f (%s)" % [what, bad[what][0], bad[what][1]])
	print("At most %d triangles" % most)
	print("Crab figure test passed" if bad.is_empty() else "Crab figure test failed")
	quit(0 if bad.is_empty() else 1)


func _note(what: String, by: float, where: String) -> void:
	if not bad.has(what) or bad[what][0] < by:
		bad[what] = [by, where]


func _try(p: SmallCrabFigure, what: String, shell: TriangleMesh, kind: String, age: String) -> void:
	var habit := SmallCrabFigure.LASTS.has(what)
	p.pose = "" if habit or what in ["joy", "walk"] else what
	p.since = 0.0
	p.joy = 1.6 if what == "joy" else 0.0
	p.walking = what == "walk"
	p.airborne = what == "held"
	p.gaze = Vector3(randf_range(-2.0, 2.0), randf_range(0.0, 1.4), 1.2)
	p._doing = ""
	p.position = Vector3.ZERO
	p.settle(Vector3.ZERO, 0.0)
	if habit:
		p.play(what)
	var at := Vector3.ZERO
	for i in (72 if what in POSES else 44):
		if p.walking:
			at.z += 1.4 * 0.05
		p.beat += 0.1
		p.step(0.05, i * 0.05 + kind.length(), at, 0.0)
		if i % 3 == 2:
			_look_at(p, what if what != "" else "standing", shell, kind, age)


func _look_at(p: SmallCrabFigure, what: String, shell: TriangleMesh, kind: String, age: String) -> void:
	var who := "%s %s" % [kind, age]
	var to_shell := p.of(SmallCrabFigure.SHELL).affine_inverse()
	var r: float = SmallCrabModels.build_of(age).eye
	var tuck: float = p._now[SmallCrabFigure.TUCK]
	var head := p.of(SmallCrabFigure.HEAD)
	var eyes := []
	for i in 2:
		var eye := p.of(SmallCrabFigure.EYE_A + i)
		var middle: Vector3 = SmallCrabModels.eye_at(kind, age, i * 2.0 - 1.0)
		eyes.append(eye * middle)
		if tuck > 0.28 or eye.basis.determinant() < 0.01:  # On their way in under the rim.
			continue
		for n in 26:
			var d := Vector3((n % 3) - 1, (n / 3 % 3) - 1, (n / 9) - 1)
			if d != Vector3.ZERO:
				if _is_in(shell, to_shell * (eye * (middle + d.normalized() * r * (0.92 if tuck < 0.05 else 0.80)))):
					_note("%s: an eye in the shell" % what, 0.01, who)
	var claws := []
	for i in 2:
		var s := i * 2.0 - 1.0
		var claw := p.of(SmallCrabFigure.CLAW_A + i)
		if claw.basis.determinant() < 0.05 or tuck > 0.5:
			continue
		var on := claw * SmallCrabModels.claw_on(age, s)
		claws.append([on * Vector3(0, 0, 0.09), 0.085 * on.basis.x.length()])
		for point: Vector3 in [Vector3(0, 0, 0.078), Vector3(0.08, 0, 0.09), Vector3(-0.08, 0, 0.09), Vector3(0, 0.06, 0.08), Vector3(0, -0.06, 0.08), Vector3(0, 0, 0), Vector3(s * 0.085, 0, 0.18), Vector3(-s * 0.075, 0, 0.17), Vector3(0, 0, 0.23)]:
			var here := on * point
			for eye: Vector3 in eyes:
				if here.distance_to(eye) < r * (0.97 if what != "wipe" else 0.60):  # It wipes a shut eye.
					_note("%s: a claw in an eye" % what, r * 0.97 - here.distance_to(eye), who)
			var in_head: Vector3 = (head.affine_inverse() * here - SmallCrabModels.HEAD) / (SmallCrabModels.HEAD_HALF * SmallCrabModels.build_of(age).head)
			if in_head.length() < (0.74 if what in ["eat", "nap", "heap"] else 0.55 if what == "wipe" else 0.82) and point != Vector3.ZERO:
				_note("%s: a claw in the face" % what, 1.0 - in_head.length(), who)
			if here.y < -0.03:
				_note("%s: a claw in the ground" % what, -here.y, who)
			if tuck < 0.1 and point != Vector3.ZERO and _is_in(shell, to_shell * here):
				_note("%s: a claw in the shell" % what, 0.01, who)
	if claws.size() == 2:
		var gap: float = claws[0][0].distance_to(claws[1][0]) - claws[0][1] - claws[1][1]
		if gap < -0.012:
			_note("%s: one claw in the other" % what, -gap, who)
	if tuck < 0.1:
		for i in 6:
			var far := Vector3(-1 if i < 3 else 1, 1, 1)
			var leg := p.of(SmallCrabFigure.LEG + i)
			var knee: Vector3 = leg * (SmallCrabModels.KNEES[i % 3] * far + Vector3(0, 0.022, 0))
			var hip: Vector3 = leg * (SmallCrabModels.HIPS[i % 3] * far + Vector3(0, 0.03, 0))
			var foot: Vector3 = leg * (SmallCrabModels.FEET[i % 3] * far)
			for line: Array in [[hip, knee], [knee, foot]]:
				if not shell.intersect_segment(to_shell * line[0], to_shell * line[1]).is_empty():
					_note("%s: leg %d in the shell" % [what, i % 3], 0.01, who)


## A foot that is down does not move over the ground, however fast it goes and while it turns.
func _feet_stay() -> void:
	for fast: float in [0.6, 1.5, 2.4]:
		var p := SmallCrabFigure.new()
		root.add_child(p)
		p.dress(look, "biscuit", "grown", "", 0, Color.PINK)
		p.settle(Vector3.ZERO, 0.0)
		p.walking = true
		var at := Vector3.ZERO
		var yaw := 0.0
		var most := 0.0
		var stretched := 0.0
		for i in 240:
			yaw += 0.012
			at += Basis(Vector3.UP, yaw).z * fast / 60.0
			var before := p._feet.duplicate()
			var down := p._step.duplicate()
			p.step(1.0 / 60.0, i / 60.0, at, yaw)
			for n in 6:
				if down[n] >= 1.0 and p._step[n] >= 1.0:
					most = maxf(most, before[n].distance_to(p._feet[n]))
				stretched = maxf(stretched, (p._feet[n] - at - Basis(Vector3.UP, yaw) * p._foot_rest(n)).length())
		if most > 0.001:
			_note("a foot slides", most, str(fast))
		if stretched > 0.30:
			_note("a leg is pulled out at speed %.1f" % fast, stretched, str(fast))
		p.queue_free()


## Whether a point is inside a shell: over the plane of its rim, with no wall between it and the middle.
func _is_in(shell: TriangleMesh, at: Vector3) -> bool:
	var seat := Transform3D(Basis(Vector3.RIGHT, SmallCrabModels.LEAN), SmallCrabModels.SEAT)
	return (seat.affine_inverse() * at).y > 0.03 and shell.intersect_segment(seat * Vector3(0, 0.12, 0), at).is_empty()
