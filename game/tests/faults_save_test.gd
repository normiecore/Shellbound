extends "res://tests/faults.gd"
## Homes are never lost, and only change for another when the player asks.
##   godot --headless --path game -s res://tests/faults_save_test.gd


## The home being left used to save itself on its way out, over the one about to be opened, if anything had just changed.
func case_start_again_just_after_a_change() -> void:
	await open_home(Homes.early())
	sim.scratch()
	main.start_again()
	check(main.mode == main.Mode.WAKING and sim.state.steps_seen.is_empty(), "starting again starts again")
	check(main.save_file.read().save_id == sim.state.save_id, "and the new home is the one that is saved")


func case_open_another_home_just_after_a_change() -> void:
	await open_home(Homes.early())
	var other := Homes.early()
	other.save_id = "another"
	sim.scratch()
	main.save_file.write(other)
	sim.scratch()
	main.swap_home(0.0)
	check(sim.state.save_id == "another", "the home that was put in the file is the one that opens")
