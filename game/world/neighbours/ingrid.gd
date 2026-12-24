extends RefCounted
## Ingrid, the chinstrap who lives on the iceberg, and whoever has come across to it. She is on every one that comes, beside
## a ring of pebbles that is never quite right. By night she stops to look up, as anybody would.

const ACTS := {
	"day": [["habit", 5.0], ["", 5.0], ["habit", 5.0], ["", 8.0]],
	"night": [["", 14.0], ["habit", 5.0], ["", 9.0]],
}
const YAW := 1.1  ## Towards the beach, where people come from.


static func here(sim: Sim, place: String, light: String) -> Dictionary:
	if not Berg.is_at(sim, place) or not Named.all().has("ingrid"):
		return {}
	var out := {"ingrid": {"at": Iceberg.INGRID, "yaw": YAW, "acts": ACTS.night if light == "night" else ACTS.day}}
	if place == sim.state.crab.place and Berg.has_norris(sim, float(sim.state.last_seen_utc)):
		sim.came_across.norris = true  # Once he is over he stays for the rest of the visit.
		out.norris = {"at": Iceberg.BESIDE_INGRID, "yaw": -2.2, "acts": [["", 6.0], ["check", 3.4], ["", 7.0], ["sigh", 2.6]]}
	return out
