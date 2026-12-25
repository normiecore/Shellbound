class_name Growing
extends RefCounted
## Seeds, water, and what a grown plant gives. Asked through Sim, which has a short way to each.


static func _stage_seconds(sim: Sim, id: String) -> float:
	return sim.content.plants.get(id, {}).get("grow_hours", 24.0) * Sim.HOUR / sim.content.rules.growth_stages  # One from a later build waits a day.


static func _add_plant(sim: Sim, id: String, tile: Vector2i, from: String, now: float) -> Dictionary:
	var plant := {"uid": sim._uid(), "id": id, "tile": [tile.x, tile.y], "planted_utc": now, "from_place": from,
		"stage": 0, "stage_ready_utc": now + _stage_seconds(sim, id) * Workshop.haste(sim, tile), "cared_this_stage": false, "gift_ready_utc": null}
	sim.state.home.plants.append(plant)
	return plant


static func plant_seed(sim: Sim, id: String, tile: Vector2i, now: float) -> Dictionary:
	if int(sim.state.bag.seeds.get(id, 0)) < 1 or not sim.can_plant(tile):
		return {}
	sim.state.bag.seeds[id] = int(sim.state.bag.seeds[id]) - 1
	if sim.state.bag.seeds[id] == 0:
		sim.state.bag.seeds.erase(id)
	var plant := _add_plant(sim, id, tile, sim.state.bag.seed_sources.get(id, sim.state.crab.place), now)
	if sim.is_first_visit():
		plant.stage_ready_utc = minf(plant.stage_ready_utc, now + sim.content.rules.first_visit.sprout_seconds)
	sim.mark_seen("planted")
	sim._check_terraces(now)
	return plant


## A seed that was sown by mistake is a seed again. Only until it has come up.
static func unplant(sim: Sim, plant: Dictionary) -> bool:
	if int(plant.get("stage", 1)) != 0:
		return false
	sim.state.home.plants.erase(plant)
	sim.state.bag.seeds[plant.id] = int(sim.state.bag.seeds.get(plant.id, 0)) + 1
	sim.dirty = true
	return true


## Water a plant. Works once per stage and takes a quarter off what is left of it, or a third after a meal.
static func care(sim: Sim, plant: Dictionary, now: float) -> bool:
	if not sim.can_care(plant):
		return false
	plant.cared_this_stage = true
	if plant.stage_ready_utc == null:  # The first seedling, which has been waiting for this.
		plant.stage = 1
		plant.stage_ready_utc = now + 75.0
	else:
		var left: float = maxf(0.0, plant.stage_ready_utc - now)
		plant.stage_ready_utc = now + left * (1.0 - (Kitchen.FED_CARE if Kitchen.is_fed(sim, now) else sim.content.rules.care_cuts_remaining_stage_by))
	sim.mark_seen("water")
	sim.dirty = true
	return true


## Pick what a grown plant is offering, and one more where bees come. Returns {gift, seed, n} or nothing.
static func pick(sim: Sim, plant: Dictionary, now: float) -> Dictionary:
	if not sim.has_gift(plant, now):
		return {}
	var bag: Dictionary = sim.state.bag
	var n := int(sim.content.rules.harvest_gives.gift) + int(Links.has_bees(sim, plant)) + int(plant in Links.by_a_lamp(sim))
	bag.gifts[plant.id] = int(bag.gifts.get(plant.id, 0)) + n
	var seed_given: bool = int(bag.seeds.get(plant.id, 0)) < sim.content.rules.harvest_seed_only_if_holding_fewer_than
	if seed_given:
		bag.seeds[plant.id] = int(bag.seeds.get(plant.id, 0)) + int(sim.content.rules.harvest_gives.seed)
		bag.seed_sources[plant.id] = plant.from_place
	Colours.learn(sim, plant.id)
	var crossed := Crosses.take(sim, plant, now)
	plant.gift_ready_utc = now + sim.content.plants[plant.id].bear_hours * Sim.HOUR * Workshop.haste(sim, Sim.tile_of(plant))
	sim.mark_seen("picked")
	sim.dirty = true
	return {"gift": plant.id, "seed": seed_given, "n": n, "crossed": crossed}


## One picked thing leaves the satchel.
static func give_away(sim: Sim, plant_id: String) -> bool:
	var gifts: Dictionary = sim.state.bag.gifts
	if int(gifts.get(plant_id, 0)) < 1:
		return false
	gifts[plant_id] = int(gifts[plant_id]) - 1
	if gifts[plant_id] == 0:
		gifts.erase(plant_id)
	sim.dirty = true
	return true


static func give_gift(sim: Sim, plant_id: String) -> bool:
	if not give_away(sim, plant_id):
		return false
	sim.state.crab.gifts = int(sim.state.crab.gifts) + 1
	sim.dirty = true
	return true


## A bowl of something, which counts as a present like any other.
static func give_dish(sim: Sim, dish: String) -> bool:
	if not Kitchen.take_bowl(sim, dish):
		return false
	sim.state.crab.gifts = int(sim.state.crab.gifts) + 1
	sim.crabs.saw("dishes", dish)
	return true


static func _advance_plants(sim: Sim, now: float) -> void:
	var wet := Workshop.watered(sim)
	for plant: Dictionary in Rooms.plants(sim):
		if not sim.content.plants.has(plant.id):
			continue
		while not sim.is_grown(plant) and plant.stage_ready_utc != null and plant.stage_ready_utc <= now:
			var at: float = plant.stage_ready_utc
			plant.stage = int(plant.stage) + 1
			plant.cared_this_stage = false
			sim.dirty = true
			if sim.is_grown(plant):
				plant.stage_ready_utc = null
				plant.gift_ready_utc = at
				if not sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "grown" and e.id == plant.id):
					sim._event("grown", plant.id, at)
				sim.happened.emit("grown", str(plant.uid))
			else:
				plant.stage_ready_utc = at + _stage_seconds(sim, plant.id) * Workshop.haste(sim, Sim.tile_of(plant), plant)
				if wet.has(Sim.tile_of(plant)):  # Watered the moment it can be, also while nobody was here.
					Workshop.soak(sim, plant, at)
				sim.happened.emit("stage", str(plant.uid))
		if wet.has(Sim.tile_of(plant)):
			Workshop.soak(sim, plant, now)
