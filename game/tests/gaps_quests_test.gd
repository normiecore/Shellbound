extends "res://tests/faults.gd"
## Small promises about what there is to do: the line at the top leads to whoever is waiting, and the page In mind says
## something true about each thing on it, wherever it is read.
##   scripts/test.py gaps_quests


func _task(id: String) -> Dictionary:
	for t: Dictionary in Tasks.all(sim, main.words):
		if t.id == id:
			return t
	return {}


## A home at a landing with these favours asked for, and one of them at the top.
func _with_favour(place: String, id: String, people: Dictionary, events := []) -> void:
	await home_at(place, func(s: Dictionary) -> void:
		s.people = people
		s.places.merge({"washing_cove": {"spots": [], "visits": 2, "refills_utc": 0.0}, "long_sand": {"spots": [], "visits": 2, "refills_utc": 0.0}}))
	for e: Array in events:
		sim._event(e[0], e[1], main.clock.now())
	Favours.ask(sim, id, main.clock.now())
	Hopes.pick(sim, "favour:" + id)
	main.arrivals.know_all()
	main.nipper._rethink()


## "Tell Nell" said what to do, and a touch on it did nothing.
func case_telling_somebody_leads_to_them() -> void:
	await _with_favour("washing_cove", "f_line", {"nell": {"talks": 4}}, [["sewed", "scarf"], ["sewed", "straw_hat"]])
	var key: String = main.nipper.key_of(["hope_tell"])
	check(key != "", "Nell is to be told")
	main.nipper.choose(key)
	await until(func() -> bool: return main.close.is_on() and main.close.talks_to == "Nell", "a touch on the line goes down to her and into the talk", 60.0)
	check(main.shore != null and sim.state.favours.asked.has("f_line"), "down on the beach: %s" % main.hud.toast_text())
	main.close.finish()
	main.hud.close()


## Somebody who gets about can't be gone to. The line used to say the same words again.
func case_somebody_who_gets_about() -> void:
	await _with_favour("washing_cove", "lost_hat", {"holiday": {"talks": 2}, "boat_child": {"talks": 1}})
	main.nipper.choose(main.nipper.key_of(["hope_favour"]))
	await wait(0.3)
	check(main.shore == null and main.hud.toast_text().contains("Long Sand"), "it says where to look: %s" % main.hud.toast_text())
