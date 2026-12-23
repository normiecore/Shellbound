class_name Plumage
extends RefCounted
## The parts that every bird has, for the kinds in look/models/animals/. Colours are a Color or a function, as MeshKit takes.
## s is -1 for the bird's left, the -x side, and 1 for its right.


## A folded wing lying along the body, on joint folded_l or folded_r. `path` goes from the shoulder to the tip of the longest
## feather, on the +x side. `sizes` are Vector2(how far it stands out, half its height). The colour gets (u, v, point): v runs
## from shoulder to tip, u is 0 along the lower edge and 0.5 along the upper one.
static func folded(a: Animal, s: float, path: Array, sizes: Array, color: Variant, nu := 9, nv := 9) -> void:
	var here := path.map(func(p: Vector3) -> Vector3: return Vector3(p.x * s, p.y, p.z))
	a.joint("folded_l" if s < 0.0 else "folded_r", here[0], "body")
	a.loft(here, sizes, color, nu, nv)


## A spread wing, on joints wing_l and tip_l or their right-hand twins, straight out to the side and level. `span` is one wing.
## `chord` is how deep it is front to back at the body. `point` 0 is broad and round, 1 long and narrow. `sweep` takes the tip
## back. `fingers` cuts the end into separate feathers, as eagles have. The colour gets (along, across, point): along is 0 at the
## body and 1 at the tip, across is 0 at the front edge and 1 at the back one. The wing is hidden while the bird isn't flying.
static func spread(a: Animal, s: float, root: Vector3, span: float, chord: float, color: Variant, point := 0.4, sweep := 0.25, fingers := 0, nu := 12, nv := 4) -> void:
	var side := "l" if s < 0.0 else "r"
	var at := Vector3(root.x * s, root.y, root.z)
	a.joint("wing_" + side, at, "body")
	var elbow := at + Vector3(s * span * 0.45, 0, 0)
	a.joint("tip_" + side, elbow, "wing_" + side)
	a.share("wing_" + side, "tip_" + side, func(p: Vector3) -> float: return smoothstep(0.36, 0.56, absf(p.x - at.x) / span))
	a.sheet(nu, nv, func(u: float, v: float) -> Vector3:
		var wide := chord * lerpf(1.0, lerpf(0.72, 0.30, point), smoothstep(0.25, 0.85, u)) * sqrt(maxf(1.0 - pow(u, lerpf(9.0, 3.2, point)), 0.0008))
		var front := chord * (0.42 + 0.16 * sin(clampf(u / 0.5, 0.0, 1.0) * PI) - sweep * pow(maxf(u - 0.35, 0.0) / 0.65, 1.7))
		var cut := 0.0
		if fingers > 0 and u > 0.7:
			cut = 0.16 * chord * absf(sin((u - 0.7) / 0.3 * PI * fingers)) * smoothstep(0.7, 0.85, u)
		return at + Vector3(s * u * span, (0.10 * sin(u * PI) - 0.10 * v * v) * chord, front - v * (wide - cut)), color)


## A tail of feathers on joint "tail", from `at` towards `tip`. `wide` is how far across it is at the end, `round_` 1 for a fan,
## 0 for square and -1 for a fork. The colour gets (across, along, point), with along 1 at the end.
static func tail(a: Animal, at: Vector3, tip: Vector3, narrow: float, wide: float, color: Variant, round_ := 0.3, nu := 6, nv := 5) -> void:
	a.joint("tail", at, "body")
	var back := tip - at
	a.sheet(nu, nv, func(u: float, v: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var long := 1.0 - 0.22 * round_ * x * x if round_ >= 0.0 else 1.0 - 0.45 * -round_ * (1.0 - absf(x))
		return at + back * v * long + Vector3(x * lerpf(narrow, wide, v) * 0.5, 0.012 * (1.0 - x * x), 0), color)


## A leg on joint leg_l or leg_r, from the hip to the ground, with three toes in front and one behind, or webbed. `thigh` is the
## feathered top: how thick it is, or 0 for none.
static func leg(a: Animal, s: float, hip: Vector3, foot: Vector3, thick: float, toe: float, color: Color, thigh := 0.0, feather: Variant = null, webbed := false) -> void:
	var from := Vector3(hip.x * s, hip.y, hip.z)
	var to := Vector3(foot.x * s, thick * 0.8, foot.z)
	a.joint("leg_l" if s < 0.0 else "leg_r", from, "all")
	var knee := from.lerp(to, 0.42) + Vector3(0, 0, -(from.y - to.y) * 0.13)
	a.kit.tube([from, knee, to], [thick * 1.15, thick * 0.95, thick], color, 5, 4)
	if thigh > 0.0:
		a.kit.ball(from.lerp(knee, 0.25), Vector3(thigh, (from.y - knee.y) * 0.85, thigh * 1.25), feather if feather != null else color, 7, 5)
	if webbed:
		a.sheet(4, 2, func(u: float, v: float) -> Vector3:
			var x := u * 2.0 - 1.0
			return to + Vector3(x * toe * 0.62 * v, 0.003 + 0.010 * (1.0 - v), v * toe * (1.0 - 0.18 * absf(sin(u * TAU)))), color)
	else:
		for j in 3:
			a.kit.tube([to, to + Vector3((j - 1) * toe * 0.52, -thick * 0.3, toe * (1.0 if j == 1 else 0.82))], [thick * 0.85, thick * 0.55], color, 4, 1)
	a.kit.tube([to, to + Vector3(0, -thick * 0.3, -toe * 0.5)], [thick * 0.8, thick * 0.5], color, 4, 1)
