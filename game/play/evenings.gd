class_name Evenings
extends RefCounted
## A tale or a record shared with whoever is in the same room. Whoever is awake comes over when it begins. Whoever is asleep
## is left to sleep. Afterwards there is a line about it, and nobody minds if it stops half way.

const MOST := 2


## Calls over whoever is awake in the room: to `thing`, or to the player. Returns who is there for it, as
## Housemates.inside() has them: those who came, or else those who sleep through it.
static func gather(game: Node, thing := {}) -> Array:
	var mates: Variant = game.get("housemates")
	if mates == null:
		return []
	var here: Array = mates.inside()
	var awake := here.filter(func(c: Dictionary) -> bool: return c.free).slice(0, MOST)
	var from: Node = mates if game.rooms.on() else game.kin
	for each: Dictionary in awake:
		from._send(from._one_of(int(each.uid)), "near", thing)
	return awake if not awake.is_empty() else here.filter(func(c: Dictionary) -> bool: return from._one_of(int(c.uid)).asleep).slice(0, 1)


## It is over, or well under way. `what` is tale or record.
static func heard(game: Node, who: Array, what: String) -> void:
	who = who.filter(func(c: Dictionary) -> bool: return is_instance_valid(c.node))  # One of them may have gone out since.
	if who.is_empty():
		return
	for each: Dictionary in who:
		Kin.be_kind(game.sim, Kin.by_uid(game.sim, int(each.uid)), "company")
	var key: String = what + ("_asleep" if not who[0].free else "_two" if who.size() > 1 else "")
	var line: String = Sayings._in_turn(game.sim, "evening " + key, game.content.said.indoors[key])
	line = line.format({"name": who[0].name, "other": who[-1].name})
	game.hud.say(line.left(1).to_upper() + line.substr(1), 5.0)
