extends "res://tests/pastime_kit.gd"
## Somebody comes across to the ice when they have something to tell there, stands beside whoever lives on it, says it, and stays
## for the rest of the visit. Played with made-up words, so that it holds whatever is written in data/neighbours.json.


func play() -> void:
	var real := Named._data
	Named._data = {"ties": {}, "neighbours": {
		"norris": {"name": "Somebody", "at": "sounding_caves", "animal": "little_penguin", "lines": ["Hm."], "chapters": [
			{"id": "met", "says": ["Hello."]}, {"id": "ice", "after": [{"berg": "on"}], "says": ["Here we are.", "ingrid: Who's this?"]}, {"id": "low", "after": [{"at": "washing_cove"}], "says": ["Well."]}]},
		"ingrid": {"name": "Another", "at": "iceberg", "animal": "adelie", "before": ["~ She counts her pebbles."], "chapters": [{"id": "met", "after": [{"chapter": "norris:ice"}], "says": ["Oh."]}]}}}
	var now: float = main.clock.now()
	sim.state.neighbours = {"norris": {"told": {"met": now - 3.0 * 86400.0}, "days": 1, "last_day": "", "choice": {}, "at": "", "said": {}}}
	light("day")
	sim.state.crab.place = "sounding_caves"
	Berg.arrive(sim, now, Berg.STOP)
	main.chill.place()
	await stand_on("sounding_caves")
	await wait(3.0)
	var spots: NeighbourSpots = main.whereabouts.spots["sounding_caves"]
	check(spots.has("ingrid") and spots.has("norris"), "both are on the ice")
	for id: String in ["ingrid", "norris"]:
		check(Iceberg.has(Vector2i(floori(spots.ones[id].node.position.x + 8.0), floori(spots.ones[id].node.position.z + 8.0))), "%s stands on it" % id)
	check(spots.ones.ingrid.manner == "not_yet", "she isn't to be talked to yet")
	main.walker.enter(Vector2i(-2, 13), main.shore.at, main.shore.can_walk)
	main.view.recentre()
	await wait(2.5)
	check(sim.on_ice and spots.ones.norris.manner == "news", "on the ice there is something to tell")
	await picture("both")
	main.whereabouts.talk("norris")
	await wait(2.5)
	await picture("talk")
	for i in 4:
		if main.hud.is_open():
			await tap_at(Vector2(195, 420))
			await wait(1.0)
	check(Named.is_told(sim, "norris", "ice"), "it has been told")
	await wait(3.0)
	check(spots.has("norris") and Berg.has_norris(sim, main.clock.now()), "and nobody vanishes afterwards")
	Named._data = real
