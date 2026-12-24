class_name PoolYoung
extends Node3D
## The three small ones who come late in the Green Pool's story, where the two they belong to live: at the pool or in the
## garden. When they are there is in core/pool_days.gd. They have no talk of their own. Touched, they look up and make something of
## it, and nobody walks through them: they step aside.

const SMALL := 0.31  ## Beside those they take after.
const EASY := 0.3  ## How finely they are drawn. They are small.
const STEP := 0.30  ## Metres a second.
## Whom each takes after, where it is when all are about and when all are asleep, which way it looks, and what it does.
const ALL := [
	{"id": "june", "like": "pearl", "at": Vector3(0.17, 0, 0.20), "bed": Vector3(-0.13, 0, 0.05), "yaw": 0.36, "acts": [["sing", 6.0], ["sit", 7.0], ["listen", 4.0]]},
	{"id": "olive", "like": "walter", "at": Vector3(-0.08, 0, 0.22), "bed": Vector3(0.12, 0, 0.09), "yaw": -0.34, "acts": [["wave_off", 4.4], ["sit", 3.0], ["wave_off", 4.4], ["listen", 5.0]]},
	{"id": "len", "like": "walter", "at": Vector3(-0.26, 0, -0.05), "bed": Vector3(0.02, 0, -0.12), "yaw": -0.54, "acts": [["sit", 21.0], ["listen", 8.0]]},
]
const FLANNEL := 0.54  ## The size of what they sleep on, beside a bed of towels.
const BESIDE := Vector3(-1.18, 0, 0.14)  ## At the pool, from the middle of the spring.
const SHELF := Vector3(-0.02, 0, -0.34)
const ROOM := 0.55  ## How near somebody has to come for them to step aside.

var how := ""
var shelf := false
var tile: Variant = null  ## Where they are in the garden.
var ones: Array[Animal] = []
var _aside := Vector3.ZERO
var _glad := {}  ## Which of them has been touched, to the seconds it will go on about it.


## Puts them where the story has them, inside `spots`, or takes them away.
static func dress(spots: NeighbourSpots, place: String, sim: Sim) -> void:
	var wanted := PoolDays.young(sim, place)
	var made := PoolDays.has_shelf(sim, place)
	var old := spots.get_node_or_null("young") as PoolYoung
	var at := Vector3.INF
	var tile: Variant = null
	if wanted != "" or made:
		if place == "home":
			tile = PoolDays.young_tile(sim, old.tile if old else null)
			at = spots._middle.call(tile) if tile != null else Vector3.INF
		else:
			var beside: Vector2i = PoolDays.SPRING - Vector2i(1, 0)
			at = spots._middle.call(PoolDays.SPRING) + BESIDE
			at.y = Shore.tile_height("river_mouth", beside)
	if old and at != Vector3.INF and old.how == wanted and old.shelf == made and old.position.is_equal_approx(at):
		return
	if old:
		spots.remove_child(old)
		old.queue_free()
	if at == Vector3.INF:
		return
	var here := PoolYoung.new()
	here.name = "young"
	here.how = wanted
	here.shelf = made
	here.tile = tile
	here.position = at
	here.rotation.y = PI if place == "home" else 0.0  # Seen from the other side there.
	spots.add_child(here)
	here._build(spots._look)


func _build(look: Look) -> void:
	if shelf:
		var m := MeshKit.new(186)
		SpringModels.shelf(m)
		_quiet(look.put(m, self, SHELF)).rotation.y = PI + 0.25
	if how == "asleep":
		var m := MeshKit.new(183)
		SpringModels.bed(m)
		_quiet(look.put(m, self)).scale = Vector3.ONE * FLANNEL
	for each: Dictionary in ALL if how != "" else []:
		var a: Animal = Regulars.make(look, each.like)
		a.scale *= SMALL
		a.young = 1.0
		a.name = each.id
		a.clock = 5.0 * ones.size()
		a.position = _place(each)
		a.rotation.y = PI + each.yaw  # Towards whoever comes from inland.
		_quiet(a).lod_bias = EASY
		add_child(a)
		ones.append(a)


func _quiet(node: GeometryInstance3D) -> GeometryInstance3D:
	node.set_meta("no_shadow", true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _place(each: Dictionary) -> Vector3:
	return each.bed + Vector3(0, 0.055 * FLANNEL, 0) if how == "asleep" else each.at


## `person` is where the player is, in the space this is in.
func step(dt: float, person: Vector3, light: String) -> void:
	var off := position - person
	off.y = 0.0
	var wanted := off.normalized() * (ROOM - off.length()) if how == "about" and off.length() < ROOM and off.length() > 0.01 else Vector3.ZERO
	_aside = _aside.move_toward(basis.inverse() * wanted, dt * STEP * 2.0)
	for i in ones.size():
		var a := ones[i]
		var each: Dictionary = ALL[i]
		var to := _place(each) + _aside
		var gone := a.position.distance_to(to)
		a.position = a.position.move_toward(to, dt * STEP)
		gone -= a.position.distance_to(to)
		_glad[i] = maxf(0.0, float(_glad.get(i, 0.0)) - dt)
		a.near = a.transform.affine_inverse() * (transform.affine_inverse() * person + Vector3(0, 0.9, 0)) if _glad[i] > 0.0 else Vector3.INF
		a.mood = "glad" if _glad[i] > 0.0 else ""
		if gone > 0.0001:
			a.play("go")
		elif _glad[i] > 0.0:
			a.play("listen" if how == "about" else "sleep")
		elif how == "asleep" or light == "night":
			a.play("sleep")
		else:
			a.play(_act(each.acts, a.clock))
		a.step(dt, gone / a.scale.x)


func _act(acts: Array, t: float) -> String:
	var round := 0.0
	for each: Array in acts:
		round += each[1]
	t = fmod(t, round)
	for each: Array in acts:
		t -= each[1]
		if t < 0.0:
			return each[0]
	return acts[0][0]


## The one nearest a touch, and how far from it on the screen: [which, points], or [-1, INF].
func nearest(game: Node, at: Vector2) -> Array:
	var best := [-1, INF]
	for i in ones.size():
		var gap: float = game.screen_gap(ones[i].global_position + Vector3(0, 0.08, 0), at)
		if ones[i].is_visible_in_tree() and gap < best[1]:
			best = [i, gap]
	return best


func touched(which: int) -> void:
	_glad[which] = 3.5
