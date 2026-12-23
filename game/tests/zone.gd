extends SceneTree
## Says how far the game thinks this phone's time is from UTC, for faults_clock_test.gd.


func _initialize() -> void:
	print("zone %s" % GameClock.zone())
	quit()
