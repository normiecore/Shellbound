extends "res://tests/faults.gd"
## Faults where things that were already there meet what is new in the satchel.
##   scripts/test.py faults_today_play


func a_garden() -> void:
	await quiet_home([["bench", 3, 1]])
	sim.state.bag.seeds = {"sea_daisy": 3, "taro": 2, "banksia": 2}
	main._start_whale()
	main._whale_t = 8.0


## Somebody trying where a bench would stand had the view fly up to a whale from under the finger that was moving it.
func case_whale_while_trying_a_thing_out() -> void:
	await a_garden()
	main.trying.open("bench")
	await wait(5.0)
	check(main._whale_t > 11.0 and main.trying.id == "bench" and main.view.shot == "home", "the view stays with what is being tried out")
	main.trying.close()
	await wait(0.5)
	check(main.view.shot == "whale", "and then there is time to look up")
	main._end_whale()
	main.set_mode(main.Mode.HOME)


## With a finger on a seed in the satchel as a whale came over, the satchel shut and the view flew up. The seed still came
## out with the finger, and was planted somewhere nobody was looking.
func case_whale_with_a_finger_on_the_satchel() -> void:
	await a_garden()
	main.satchel.open()
	await wait(1.0)
	var cloth: Cloth = main.hud.cloth
	var at := cloth.middle_of(1)
	touch(at, true)
	check(cloth.held == 1, "a finger is on something in the satchel")
	await wait(4.0)
	check(main._whale_t > 11.0 and cloth.open and main.view.shot == "home", "the satchel stays open under it")
	touch(at, false)
	await wait(0.5)
	check(not cloth.open and main.view.shot == "whale", "and then there is time to look up")
	main._end_whale()
	main.set_mode(main.Mode.HOME)
