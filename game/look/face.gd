class_name Face
extends RefCounted
## The face of an animal who may be somebody: large eyes with lids, a gaze that follows you, and a mouth that moves. Those who
## are only passing keep the plain bright eyes of Figure.eyes(). In an animal's build():
##   Face.eyes(a, Vector3(0.06, 0.43, 0.21), 0.036, {"lid": fur, "iris": Color("6b452f")})   # the one on the +x side
##   Face.mouth(a, Vector3(0, 0.35, 0.31), [Vector3(0.026, 0.341, 0.304), ...], 0.005, color)
## and in its ABOUT, "face": {"yaw": ...} with the same yaw (and flip), and what is usual for its kind, added to every mood: see MOODS.
## Animal.step() calls pose(), which turns `mood` and `talking` into where the lids, eyes, mouth, ears and head are.

const JOINTS := ["gaze_l", "gaze_r", "lid_l", "lid_r", "low"]
const OPEN := 0.78  ## Where the edge of the upper lid is drawn, as an angle above the middle of the eye.
const UNDER := -0.95  ## And the lower one.
const SHUT := -0.38  ## Where they meet.
const YAW := 0.45  ## Radians that an eye looks out to its side, unless ABOUT says otherwise.
const PITCH := 0.16  ## And up, because whoever they talk to is taller.
const REACH := Vector2(0.42, 0.30)  ## How far an eye turns, across and up.

## What a mood does. `top` and `low` are the edges of the lids; `slant` lifts the inner ends of the upper lids (worried) or
## lowers them (cross); `smile` lifts the corners of the mouth; `open` is how far it stands open; `ears` perks or droops them;
## `nod` and `roll` are how the head is held, `lean` the body, and `look` how much it looks at you and not past you.
const MOODS := {
	"": {"top": 0.84, "low": -0.95, "slant": 0.12, "smile": 0.12, "look": 1.0},
	"glad": {"top": 0.88, "low": -0.46, "slant": 0.20, "smile": 0.32, "open": 0.16, "ears": 0.25, "nod": -0.06, "roll": 0.10, "look": 1.0},
	"curious": {"top": 1.10, "low": -1.15, "slant": 0.06, "smile": 0.10, "ears": 0.35, "nod": -0.02, "roll": 0.26, "lean": 0.10, "look": 1.0},
	"wary": {"top": 0.52, "low": -0.66, "slant": -0.05, "smile": -0.18, "ears": -0.30, "nod": 0.07, "lean": -0.10, "look": 1.0},
	"sad": {"top": 0.46, "low": -0.90, "slant": 0.42, "smile": -0.50, "ears": -0.55, "nod": 0.24, "roll": -0.05, "look": 0.45},
	"cross": {"top": 0.50, "low": -0.62, "slant": -0.42, "smile": -0.42, "ears": -0.40, "nod": 0.10, "lean": 0.06, "look": 1.0},
	"shy": {"top": 0.60, "low": -0.80, "slant": 0.24, "smile": 0.20, "ears": -0.25, "nod": 0.20, "roll": -0.20, "look": 0.25},
	"tired": {"top": 0.16, "low": -0.76, "slant": 0.14, "smile": -0.05, "ears": -0.35, "nod": 0.12, "look": 0.7},
	"surprised": {"top": 1.32, "low": -1.35, "slant": 0.12, "open": 0.75, "ears": 0.50, "nod": -0.12, "lean": -0.08, "look": 1.0},
	"proud": {"top": 0.30, "low": -0.62, "slant": 0.04, "smile": 0.28, "ears": 0.15, "nod": -0.22, "lean": -0.10, "look": 0.6},
}
## What shows by itself on somebody who hasn't been given a mood, from what it is doing.
const DOING := {"wary": "wary", "gentle": "glad"}
## What somebody is like, on top of its kind and its mood, so that two of a kind don't look at you in the same way. `tempo`
## is how quickly it goes about being itself. See Animal.nature.
const NATURES := {
	"bold": {"top": 0.08, "slant": -0.10, "nod": -0.07, "lean": 0.04, "smile": 0.04, "tempo": 1.1},
	"dreamy": {"top": -0.20, "slant": 0.10, "roll": 0.14, "ears": -0.10, "look": -0.35, "tempo": 0.75},
	"fussy": {"slant": -0.18, "low": 0.10, "smile": -0.10, "nod": 0.05, "tempo": 1.3},
	"bashful": {"slant": 0.16, "nod": 0.11, "roll": -0.10, "ears": -0.15, "look": -0.40, "tempo": 0.9},
	"jolly": {"low": 0.28, "smile": 0.16, "roll": 0.05, "ears": 0.12, "tempo": 1.15},
	"grave": {"top": -0.30, "slant": 0.06, "nod": 0.03, "smile": -0.08, "tempo": 0.65},
	"nosy": {"top": 0.20, "roll": 0.18, "lean": 0.08, "ears": 0.25, "nod": 0.03, "tempo": 1.2},
}
const PARTS := ["top", "low", "slant", "smile", "open", "ears", "nod", "roll", "lean", "look"]
enum { TOP, LOW, SLANT, SMILE, GAPE, EARS, NOD, ROLL, LEAN, LOOK }


# --- Drawing ------------------------------------------------------------------------------------------------------


## A pair of eyes. `with` may have: lid, the fur or skin round them; iris; white; yaw; share, how much of the eye the iris
## fills; pupil, how much of the iris; flip, for somebody who hangs upside down.
static func eyes(a: Animal, at: Vector3, size: float, with := {}, from := "head") -> void:
	var m := a.kit
	var was := [m.glow, m.stuff]
	var lid := Color(with.get("lid", Color("8a6a50")))
	var iris := Color(with.get("iris", Color("6a4630")))
	var white := Color(with.get("white", Color("f6ead6")))
	var yaw: float = with.get("yaw", YAW)
	var share: float = with.get("share", 0.86)
	var hole: float = with.get("pupil", 0.70)
	m.glow = Figure.FACE
	a.joint("low", m.xf * Vector3(0, at.y, at.z), from)
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var p := Vector3(at.x * s, at.y, at.z)
		var on := _way(yaw * s, with.get("flip", false))
		m.stuff = "eye"
		a.on(from)
		_cap(m, p, on, size, 1.62, 12, 5, func(v: float) -> Color: return white.darkened(0.16 * smoothstep(0.6, 1.0, v)))
		# Two spots of light that hold still while the eye turns under them.
		m.ball(p + on * (Vector3(-0.30 * s, 0.34, 0.90).normalized() * 0.94) * size, Vector3(0.21, 0.23, 0.14) * size, Figure.GLINT * 1.3, 6, 4)
		m.ball(p + on * (Vector3(0.20 * s, -0.26, 0.93).normalized() * 0.99) * size, Vector3.ONE * 0.085 * size, Color("cfe0ea"), 4, 3)
		a.joint("gaze_" + side, m.xf * p, from)
		_cap(m, p, on, size * 1.025, share, 14, 4, func(v: float) -> Color: return iris.lightened(0.10).lerp(iris.darkened(0.55), smoothstep(0.84, 0.96, v)))
		_cap(m, p, on, size * 1.045, share * hole, 12, 2, func(_v: float) -> Color: return Color("17131b"))
		m.stuff = ""
		a.joint("lid_" + side, m.xf * p, from)
		_lid(m, p, on * Basis(Vector3.RIGHT, -OPEN), size * 1.13, 1.0, lid)
		a.on("low")
		_lid(m, p, on * Basis(Vector3.RIGHT, -UNDER), size * 1.10, -1.0, lid)
	m.glow = was[0]
	m.stuff = was[1]
	a.on(from)


## Which way an eye looks. `flip` is for somebody who hangs upside down.
static func _way(yaw: float, flip: bool) -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI if flip else 0.0) * Basis(Vector3.RIGHT, -PITCH)


## A piece of a ball, looking along +z.
static func _cap(m: MeshKit, at: Vector3, on: Basis, r: float, reach: float, nu: int, nv: int, color: Callable) -> void:
	m.surf(nu, nv, func(u: float, v: float) -> Vector3:
		return at + on * Vector3(sin(v * reach) * cos(u * TAU), sin(v * reach) * sin(u * TAU), cos(v * reach)) * r,
		func(_u: float, v: float, _p: Vector3) -> Color: return color.call(v), true)


## Half a bowl over the eye, its edge a soft rim turned in. `up` is -1 for the lower one.
static func _lid(m: MeshKit, at: Vector3, on: Basis, r: float, up: float, color: Color) -> void:
	m.surf(12, 6, func(u: float, v: float) -> Vector3:
		var a := minf(v * 1.2, 1.0) * PI * 0.5
		var turned := maxf(0.0, v * 1.2 - 1.0) / 0.2
		var out := r * (1.0 + 0.05 * smoothstep(0.7, 1.0, v * 1.2) - 0.15 * turned)
		return at + on * Vector3(sin(a) * cos(u * TAU) * out, (cos(a) * r - 0.03 * r * turned) * up, sin(a) * sin(u * TAU) * out),
		func(_u: float, v: float, _p: Vector3) -> Color: return color.darkened(0.45 * smoothstep(0.66, 0.85, v)), true)


## A mouth: a line whose two halves lift and droop, and the dark inside, which only shows when it opens. `half` is the way
## from the middle to the corner on the +x side.
static func mouth(a: Animal, middle: Vector3, half: Array, thick: float, color: Color, inside: Vector3, from := "head") -> void:
	var m := a.kit
	for s: float in [-1.0, 1.0]:
		a.joint("mouth_l" if s < 0.0 else "mouth_r", middle, from)
		var path := [middle]
		var sizes := [thick]
		for p: Vector3 in half:
			path.append(p * Vector3(s, 1, 1))
			sizes.append(thick * lerpf(1.0, 0.7, path.size() / float(half.size() + 1)))
		m.tube(path, sizes, color, 5, 5)
	a.joint("gape", middle, from)
	m.ball(middle - Vector3(0, inside.y * 0.85, inside.z * 0.75), inside, func(_u: float, _v: float, p: Vector3) -> Color:
		return Color("3a171c").lerp(Color("c96f68"), 0.9 * smoothstep(middle.y - inside.y * 1.25, middle.y - inside.y * 1.6, p.y)), 8, 5)
	a.on(from)


# --- Every frame --------------------------------------------------------------------------------------------------


## One nature that always goes with the same words.
static func nature_for(whom: String) -> String:
	return NATURES.keys()[absi(hash(whom)) % NATURES.size()]


## What it is easing towards: the mood, on top of what is usual for its kind and for itself.
static func aims(mood: String, own: Dictionary, nature := {}) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var to: Dictionary = MOODS.get(mood, MOODS[""])
	for part: String in PARTS:
		out.append(float(to.get(part, 0.0)) + float(own.get(part, 0.0)) + float(nature.get(part, 0.0)))
	return out


## How the head, body and ears are held. Called before the pose is blended.
static func hold(a: Animal, now: PackedFloat32Array, say: float) -> void:
	var up := -1.0 if a.about.get("face", {}).get("flip", false) else 1.0
	a.tilt("head", Vector3((now[NOD] - 0.07 * say) * up, 0, now[ROLL]))
	a.tilt("body", Vector3(now[LEAN] * up, 0, 0))
	for s: float in [-1.0, 1.0]:
		var ear := "ear_l" if s < 0.0 else "ear_r"
		a.tilt(ear, Vector3(-0.35 * now[EARS], 0, s * maxf(0.0, -now[EARS]) * -0.9))
	a.tilt("jaw", Vector3(0.30 * maxf(say, now[GAPE] * 0.8) * up, 0, 0))
	a.swell("throat", Vector3(1.0 + 0.10 * say, 1.0 + 0.7 * say, 1.0 + 0.10 * say))
	a.swell("gape", Vector3(1, 1, 1) * maxf(0.001, minf(1.0, maxf(say, now[GAPE]))))


## Lids, eyes and mouth. `lids` is 0 for as the mood has them and 1 for closed.
static func pose(a: Animal, now: PackedFloat32Array, look: Vector2, lids: float) -> void:
	var own: Dictionary = a.about.get("face", {})
	var yaw: float = own.get("yaw", YAW)
	var flip: bool = own.get("flip", false)
	var turned := -1.0 if flip else 1.0
	var top := lerpf(now[TOP], SHUT, lids)
	var low := lerpf(now[LOW], SHUT + 0.25, lids)  # The lower one slips in under the upper.
	a.aim(a.names.low, Basis(Vector3.RIGHT * turned, UNDER - minf(low, top - 0.03 + 0.28 * lids)))
	for s: float in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		var out := _way(yaw * s, flip)
		var back := out.inverse()
		a.aim(a.names["lid_" + side], out * Basis(Vector3.BACK, -s * turned * now[SLANT] * (1.0 - lids)) * Basis(Vector3.RIGHT, OPEN - top) * back)
		a.aim(a.names["gaze_" + side], out * Basis.from_euler(Vector3(PITCH - look.y * turned, clampf(look.x - yaw * s, -REACH.x, REACH.x) * turned, 0)) * back)
		if a.names.has("mouth_" + side):
			# A muzzle falls away towards its sides, so a corner that is lifted also comes forward, and a mouth that droops
			# also gets smaller, or it would stand off the chin.
			var up := maxf(0.0, now[SMILE])
			var down := maxf(0.0, -now[SMILE])
			a.aim(a.names["mouth_" + side], Basis(Vector3.UP, -s * 0.55 * up) * Basis(Vector3.BACK, s * (up - 1.1 * down)) * Basis.from_scale(Vector3(1.0 - 0.8 * minf(down, 0.6), 1, 1)))
