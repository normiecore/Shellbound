class_name Iceberg
extends Node3D
## An iceberg that has run aground at the left end of a beach, near enough to step onto. It is a child of the shore and
## uses the shore's tiles, carrying on past its left edge.

const TOP := 0.72
const MIDDLE := Vector3(-11.2, 0, 6.0)  ## In the shore's own space.
const HALF := Vector2(3.05, 3.25)
const PEAK := Vector3(-4.2, 0, -0.6)
## Tiles that can be walked on, by row: first and last.
const ROWS := {11: [-4, -1], 12: [-5, -1], 13: [-5, -1], 14: [-5, -1], 15: [-5, -1], 16: [-4, -2]}
const FINDS := [Vector2i(-2, 12), Vector2i(-5, 12), Vector2i(-3, 16)]
const SEAL := [Vector2i(-5, 14), Vector2i(-4, 14)]
const BESIDE_SEAL := Vector2i(-4, 15)
const INGRID := Vector2i(-4, 12)  ## Hers, with a ring of pebbles. See world/neighbours/ingrid.gd.
const BESIDE_INGRID := Vector2i(-3, 13)  ## Whoever comes to see her.
const CHAIR := Vector2i(-3, 11)  ## For a guest of hers, once there is one.
const CHAIR_YAW := 0.35  ## Half to her and half to the sea.
const SEAT := 0.22  ## How high it is.
const SHELL := Vector2i(-2, 15)  ## Where a small crab may be waiting.

static var _chair_is_out := false  ## can_walk is asked without an iceberg at hand, and there is only ever one.

var finds: Array[Node3D] = []
var seal := Node3D.new()
var _head: MeshInstance3D
var _look: Look
var _lean := 0.0
var _chair: MeshInstance3D
var _cards: MeshInstance3D
var _glow: MeshInstance3D  ## The light it keeps for the night.


static func has(tile: Vector2i) -> bool:
	return ROWS.has(tile.y) and tile.x >= ROWS[tile.y][0] and tile.x <= ROWS[tile.y][1]


static func can_walk(tile: Vector2i) -> bool:
	return has(tile) and tile not in SEAL and tile != INGRID and not (_chair_is_out and tile == CHAIR)


static func at(tile: Vector2i) -> Vector3:
	return Vector3(tile.x - 7.5, TOP, tile.y - 7.5)


func build(look: Look) -> void:
	_look = look
	look.put_mesh(IceModels.floe(HALF, TOP, PEAK), self, MIDDLE)
	_glow = MeshInstance3D.new()
	_glow.mesh = IceModels.floe(HALF, TOP, PEAK)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://look/shaders/ice_glow.gdshader")
	_glow.material_override = paint
	_glow.set_meta("no_shadow", true)
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.position = MIDDLE
	_glow.visible = false
	add_child(_glow)
	look.put_mesh(IceModels.pebble_ring(), self, at(INGRID)).set_meta("no_shadow", true)
	_chair = look.put_mesh(IceModels.chair(), self, at(CHAIR))
	_chair.rotation.y = CHAIR_YAW
	_cards = look.put_mesh(IceModels.cards(), _chair, Vector3(0.25, 0.40, 0.06))
	furnish(false, false)
	add_child(seal)
	seal.position = (at(SEAL[0]) + at(SEAL[1])) * 0.5
	look.put_mesh(IceModels.seal_body(), seal)
	_head = look.put_mesh(IceModels.seal_head(), seal, Vector3(0.62, 0.30, 0))


## What the one who lives here has put out for a guest.
func furnish(chair: bool, cards: bool) -> void:
	_chair_is_out = chair
	_chair.visible = chair
	_cards.visible = cards


## Puts out what is lying on it for someone this warm.
func show_finds(sim: Sim, warm: bool) -> void:
	for node in finds:
		node.queue_free()
	finds.clear()
	var lying := Berg.lying(sim, warm)
	for i in sim.state.berg.finds.size():
		var node := Node3D.new()
		add_child(node)
		node.position = at(FINDS[i % FINDS.size()])
		node.rotation.y = i * 1.7
		var kind: String = sim.state.berg.finds[i]
		_look.put_mesh(FoodModels.keepsake(kind) if kind in Berg.KEEPSAKES else Scenery.pickup(kind.get_slice(":", 0)).mesh(), node)
		node.visible = i in lying
		finds.append(node)


## The tile of it a ray meets, and how far along, or null. Given in the shore's space.
static func tile_under(o: Vector3, d: Vector3) -> Array:
	if d.y > -0.001:
		return [null, INF]
	var t := (TOP - o.y) / d.y
	var p := o + d * t
	var tile := Vector2i(floori(p.x + 8.0), floori(p.z + 8.0))
	return [tile, t] if has(tile) else [null, INF]


## Whether one of the tall pieces stands between two points in the shore's space.
static func hides(what: Vector3, eye: Vector3) -> bool:
	var steps := ceili(what.distance_to(eye) / 0.25)
	for i in steps + 1:
		var p := what.lerp(eye, float(i) / maxi(steps, 1))
		for piece: Array in IceModels.TALL:
			var foot: Vector3 = MIDDLE + PEAK + piece[0]
			if p.y < piece[2] and Vector2(p.x - foot.x - 0.16 * maxf(p.y, 0.0), p.z - foot.z).length() < IceModels.width_at(piece, p.y) * 1.1:
				return true
	return false


## 0 by day, up to 1 at night.
func shine(strength: float, time: float) -> void:
	_glow.visible = strength > 0.0
	(_glow.material_override as ShaderMaterial).set_shader_parameter("strength", strength)
	(_glow.material_override as ShaderMaterial).set_shader_parameter("clock", time)


## `watcher` is where the player is, and `friend` whether they are sitting warmly beside it.
func animate(time: float, dt: float, watcher: Vector3, friend: bool) -> void:
	_lean = move_toward(_lean, float(friend), dt * 0.6)
	var soft := smoothstep(0.0, 1.0, _lean)
	var to := watcher - seal.position
	var near := Vector2(to.x, to.z).length() < 5.0
	var want := clampf(-atan2(to.z, to.x), -1.3, 1.3) if near else 0.35 * sin(time * 0.4)
	_head.rotation.y = lerp_angle(_head.rotation.y, lerpf(want, -1.15, soft), 1.0 - exp(-dt * 3.0))
	_head.rotation.z = lerpf(0.10 * sin(time * 0.9), -0.28, soft)
	seal.rotation.x = 0.16 * soft
	seal.position.z = SEAL[0].y - 7.5 + 0.22 * soft
	seal.scale.y = 1.0 + 0.02 * sin(time * 1.6)
