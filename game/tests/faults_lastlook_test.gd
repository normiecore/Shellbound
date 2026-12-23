extends "res://tests/faults.gd"
## Faults that playing at random found in the last build of 23 December.


## A page opened while the player bent down for a bottle had the letter laid over it, both on the screen at once.
func case_a_letter_waits_for_the_page() -> void:
	var state := Homes.early()
	state.steps_seen.append_array(["nipper", "packed", "rested"])
	await open_home(state)
	main.open_settings()
	await wait(1.0)
	var sheet: Node = main.hud._sheet
	main.tides._tell({"id": "bottle", "first": false, "time": 2, "letter": 1})
	await wait(1.0)
	check(main.hud._sheet == sheet and sheet != null, "Settings are still there")
	main.hud.close()
	await wait(1.0)
	check(main.hud._sheet != null and main.hud._sheet != sheet, "and then the letter is read")


## With the phone away for two minutes on a journey, the view flew the whole way after the crab.
func case_the_view_is_there_when_the_crab_is() -> void:
	await open_home(Homes.early())
	var view: View = main.view
	var there: Vector3 = view._focus + Vector3(160, 0, 0)
	view.follow(0.016, 0.0, there)
	check(view.position.distance_to(there) < 60.0, "it is with the crab at once (%.0f m)" % view.position.distance_to(there))
