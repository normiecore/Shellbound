extends "res://tests/monkey.gd"
## What pressing at random has found, each cut down to a few touches, and a short run of it.


## The early home with Nipper already met, so that nobody talks over the case.
func early() -> Dictionary:
	var state := Homes.early()
	state.steps_seen.append("nipper")
	return state


func plant_in_view() -> Dictionary:
	for plant: Dictionary in sim.state.home.plants:
		var at := on_plant(plant)
		if in_view(at) and int(main.hands.thing_at(at).get("uid", -1)) == int(plant.uid):
			return plant
	check(false, "a plant can be seen")
	return {}


func on_plant(plant: Dictionary) -> Vector2:
	return on_screen(main.home.things[int(plant.uid)].global_position + Vector3(0, 0.2, 0))


## Its picture was made anew when the gift came off, and the hand was left holding the one thrown away. Letting go then
## stopped halfway: the plant stayed out of its place and the garden was no longer drawn right.
func case_a_plant_lifted_while_it_is_being_picked() -> void:
	var state := early()
	for plant: Dictionary in state.home.plants:
		plant.stage = 3
		plant.stage_ready_utc = null
		plant.gift_ready_utc = GameClock.time() - 60.0
	await open_home(state)
	var plant := plant_in_view()
	await tap_at(on_plant(plant))
	await until(func() -> bool: return main.person.action == "pick", "it is being picked")
	var at := on_plant(plant)
	touch(at, true)
	await until(func() -> bool: return main.hands.busy(), "it can be lifted meanwhile", 3.0)
	await wait(1.0)
	check(is_instance_valid(main.hands.carrying.get("node")), "what is in the hand is still there")
	await carry(at, at + Vector2(60, 40))
	touch(at + Vector2(60, 40), false)
	await wait(1.0)
	check(not main.home._batch.held.has(int(plant.uid)), "it stands in the garden again")


## The seedling was on its way to being watered when something else came up into the hand. Nobody went back to it, and
## touching it did nothing any more, so the first morning never ended.
func case_the_first_morning_goes_on_after_something_is_lifted() -> void:
	await open_home()
	await tap_at(Vector2(195, 400))
	await wait(0.6)
	var plant: Dictionary = sim.state.home.plants[0]
	await tap_at(on_plant(plant))
	check(main.walker.is_walking(), "on the way to the seedling")
	for item: Dictionary in sim.state.home.items:
		var at := on_screen(main.home.things[int(item.uid)].global_position + Vector3(0, 0.15, 0))
		if in_view(at) and not main.hands.thing_at(at).is_empty():
			touch(at, true)
			await wait(0.5)
			touch(at, false)
			break
	await wait(2.0)
	await tap_at(on_plant(plant))
	await until(func() -> bool: return main.mode == main.Mode.NAMING, "the seedling is watered and the crab wakes")
