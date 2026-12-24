class_name Given
extends RefCounted
## The name that somebody small already has when they come to live here, so that nobody has to think of one. The player can
## change it on their page whenever they like. No two in a home share one while there are others left.


static func taken(sim: Sim) -> Array:
	return [sim.state.crab.name] + sim.crabs.mine().map(func(c: Dictionary) -> String: return c.name) + Kin.mine(sim).map(func(c: Dictionary) -> String: return c.name)


## One out of the first list that has any left. The same home and the same `uid` always get the same one.
static func pick(sim: Sim, lists: Array, uid: int) -> String:
	var had := taken(sim)
	for names: Array in lists:
		var free := names.filter(func(n: String) -> bool: return n not in had)
		if not free.is_empty():
			return free[absi(hash("%s %d" % [sim.state.save_id, uid])) % free.size()]
	return lists[-1][uid % lists[-1].size()]
