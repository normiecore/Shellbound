extends "res://tests/pastime_kit.gd"
## Lying back: joining stars at night, blowing clouds by day.

var it: Pastime


func play() -> void:
	it = pastime("stars")
	light("night")
	await wait(1.0)
	it.start()
	await wait(4.0)
	await picture("night")
	it.leave()
	light("day")
	await wait(1.5)
	it.start()
	await wait(4.0)
	await picture("day")
