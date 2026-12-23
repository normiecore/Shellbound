extends HomeSet
## Sitting and lying down on things.


func touch(thing: Dictionary, _at: Vector2) -> bool:
	match thing.id:
		"log_stool", "floor_cushion":
			sit(thing)
			return true
	return false
