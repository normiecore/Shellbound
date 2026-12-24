extends "res://tests/evening_kit.gd"
## Something comes in between while the player is in the string, the shell, the plug or the chamber. In two halves, because
## together they take nearly as long as a test may.
## Also run with: HALF=2


## Each, at each stage, with the phone put away for a moment, for hours, the game closed, or another home opened.
func case_anything_can_come_in_between() -> void:
	for id: String in (["plug", "chamber"] if OS.get_environment("HALF") == "2" else ["shell", "string"]):
		for far in (1 if id == "chamber" else 3):
			for how: String in ["call", "hours", "close", "other", "button"]:
				var it: Pastime = await ashore_for(id)
				await go_in(it, far)
				var what := "%s at %d, %s" % [id, far, how]
				touch(Vector2(200, 500), true)
				await wait(0.1)
				match how:
					"call":
						await put_away(0.01)
						await wait(2.0)
						check(it.on, what + ": it goes on")
						touch(Vector2(200, 500), false)
						await tap_at(main.pastimes._button.get_global_rect().get_center())
					"hours":
						await put_away(30.0)
					"close":
						await close_and_open()
					"other":
						main.swap_home(main.clock.skipped, true)
						sim = main.sim
						await wait(1.0)
						continue
					"button":
						touch(Vector2(200, 500), false)
						await tap_at(main.pastimes._button.get_global_rect().get_center())
				touch(Vector2(200, 500), false)
				await wait(3.0)
				check_outside(what)
				for line in odd():
					check(false, what + ": " + line)
