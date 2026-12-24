extends RefCounted
## Nettle, a young ginger quokka: a tuft that won't lie down, and a yellow daisy behind one ear. She falls over on purpose.

const Quokka := preload("res://look/models/animals/quokka.gd")
const FROM := ["quokka"]
const KINDS := [{"id": "nettle", "name": "Nettle", "back": "a56a3c", "belly": "ebcda4", "face": "bb8252", "ear": "7a4c30"}]
const ABOUT := {"size": 0.50, "coat": "fur", "speed": 1.6, "stride": 0.62, "gait": "hop", "hidden": ["leaf"],
	"face": {"yaw": 0.42, "smile": 0.16}, "acts": ["tumble"]}
const PETAL := Color("f2c230")


static func build(a: Animal, kind: int) -> void:
	Quokka.shape(a, KINDS[kind])
	a.on("head")
	var m := a.kit
	for i in 5:
		var x := (i - 2) * 0.017
		m.tube([Vector3(x, 0.488, 0.120), Vector3(x * 1.6, 0.518, 0.112 - 0.008 * (i % 2)), Vector3(x * 2.6 + 0.008, 0.540 + 0.010 * (i % 2), 0.090)], [0.011, 0.008, 0.002], Color(KINDS[kind].back).lightened(0.08 * (i % 2)), 5, 4)
	# The daisy, in front of her left ear and turned to whoever looks.
	var at := Vector3(-0.098, 0.482, 0.158)
	for i in 8:
		var t := TAU * i / 8.0
		m.ball(at + Vector3(0.026 * cos(t), 0.026 * sin(t), 0.002), Vector3(0.0125, 0.0125, 0.0055), PETAL.darkened(0.08 * (i % 2)), 6, 4)
	m.ball(at + Vector3(0, 0, 0.007), Vector3(0.0125, 0.0125, 0.008), Color("8a4b1f"), 7, 4)


static func act(a: Animal, what: String, t: float) -> void:
	if what != "tumble":
		Quokka.act(a, what, t)
		return
	# Up on her toes, over on her side with her feet in the air, a look to see who is laughing, and up again.
	var over := Animal.during(t, 0.7, 4.6, 0.35)
	var up := Animal.during(t, 0.1, 0.7, 0.2)
	a.breathe()
	a.slide("all", Vector3(0, 0.05 * up + 0.10 * over, 0))
	a.tilt("all", Vector3(0, 0, 1.45 * over))
	for leg: String in ["leg_l", "leg_r"]:
		a.tilt(leg, Vector3((0.35 * sin(t * 9.0 + (0.0 if leg == "leg_l" else 1.6)) - 0.3) * over, 0, 0))
	for arm: String in ["arm_l", "arm_r"]:
		a.tilt(arm, Vector3(-0.7 * over, 0, 0))
	a.tilt("head", Vector3(-0.1 * over, 0.45 * Animal.during(t, 2.4, 1.6, 0.3), -0.35 * over))
