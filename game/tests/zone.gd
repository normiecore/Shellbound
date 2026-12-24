extends SceneTree
## Says how far the game thinks this phone's time is from UTC, for faults_clock_test.gd. With "days", also how many days one
## evening and the next morning are for the giant crab.


func _initialize() -> void:
	print("zone %s" % GameClock.zone())
	if "days" in OS.get_cmdline_user_args():
		var sim := Sim.new(Content.new(), 7)
		var evening := 1782000000.0 - fposmod(1782000000.0, 86400.0) + 21.0 * 3600.0 - GameClock.zone()
		sim.start_new(evening - 60.0)
		for hours: float in [0.0, 2.0, 10.0]:
			sim.scratch()
			sim.tick(evening + hours * 3600.0)
		print("days %d" % Bond.days(sim))
	quit()
