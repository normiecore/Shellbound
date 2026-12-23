extends "res://tests/faults.gd"
## Faults found in resting and in the small quiet things to do.


## In a garden so full that there was nowhere to look from, resting stopped halfway with a fault twice a second, and the
## view never went anywhere else.
func case_resting_with_nowhere_to_look_from() -> void:
	var state := Homes.early()
	state.steps_seen.append_array(["nipper", "packed", "rested"])  # Or he comes to say hello, and that page waits for an answer.
	await open_home(state)
	main.uses.sit_here(0.0)
	await until(func() -> bool: return main.quiet.resting(), "somebody rests", 120.0)
	main.quiet._show({}, false)
	await wait(3.0)
	check(main.quiet.resting(), "and goes on resting")
	await until(func() -> bool: return not main.quiet._view.is_empty(), "it looks round again", 200.0)
	check(not main.quiet._view.is_empty(), "until there is somewhere to look from")
