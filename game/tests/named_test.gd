extends SceneTree
## The rules of the animals with a name, played with three made-up ones: how a story goes on, what a choice does, who turns
## up next, and that a save keeps it. Then whether what is written in data/neighbours.json can be used.

const DAY := 86400.0
const T0 := 1782000000.0

var content := Content.new()
var fails := 0


func check(name: String, ok: bool) -> void:
	print(("  ok  " if ok else "  FAIL  ") + name)
	fails += int(not ok)


func _initialize() -> void:
	written()
	rules()
	print("all good" if fails == 0 else "%d failed" % fails)
	quit(fails)


func written() -> void:
	var wrong := Named.fault(content)
	check("everything written for them can be used %s" % wrong, wrong == "")
	var long := 0
	for id: String in Named.all():
		for c: Dictionary in Named.chapters(id):
			long = maxi(long, c.get("says", []).size())
	check("nobody says more than four things in a row", long <= 4)


func rules() -> void:
	var real := Named._data
	var story := func(turn: int) -> Dictionary: return {"name": "Somebody", "turn": turn, "at": "long_sand", "chapters": [
		{"id": "met", "says": ["Hello."]},
		{"id": "wants", "says": ["I want a thing.", {"after": [{"been": "washing_cove"}], "say": "You've been to the cove."}]},
		{"id": "asks", "nights": 2, "after": [{"been": "river_mouth"}], "says": ["Which?"], "at": "home",
			"choice": {"id": "home", "ask": "Here or there?", "options": [{"id": "here", "label": "Here"}, {"id": "there", "label": "There"}]}},
		{"id": "after", "after": [{"chose": "a:home", "is": "there"}], "says": ["There it is."]}]}
	Named._data = {"neighbours": {"c": story.call(3), "a": story.call(1), "b": story.call(2), "d": story.call(4), "own": {"name": "Own way", "chapters": [{"id": "met"}]}}}
	var sim := Sim.new(content, 7)
	sim.start_new(T0)
	check("nobody is known in a new home", not Named.is_met(sim, "a") and Named.arriving(sim, T0) == "a")
	check("a story can't start itself further on", Named.tell(sim, "a", T0) and Named.step(sim, "a") == 1)
	check("nobody else turns up the same day", Named.arriving(sim, T0) == "")
	check("the next chapter needs a night", Named.ready(sim, "a", T0 + 60).is_empty() and not Named.tell(sim, "a", T0 + 60))
	check("nor does anybody turn up before the first has said what they want", Named.arriving(sim, T0 + 5 * DAY) == "")
	check("a clock turned back changes nothing", Named.ready(sim, "a", T0 - 9 * DAY).is_empty() and Named.step(sim, "a") == 1)
	var now := T0 + 40 * DAY
	check("it waits however long somebody is away", Named.ready(sim, "a", now).id == "wants")
	check("a line that doesn't fit this home isn't said", ",".join(Named.lines(sim, Named.ready(sim, "a", now))) == "I want a thing.")
	Named.tell(sim, "a", now)
	check("then there is room for the next, after a night", Named.arriving(sim, now) == "" and Named.arriving(sim, now + DAY) == "b")
	check("time alone isn't enough", Named.ready(sim, "a", now + 9 * DAY).is_empty())
	sim.state.places.river_mouth = {"visits": 1, "last_utc": now}
	check("with the thing done, it still takes its nights", sim.been_to("river_mouth") and Named.ready(sim, "a", now + DAY).is_empty() and Named.ready(sim, "a", now + 2 * DAY).id == "asks")
	now += 2 * DAY
	check("a choice waits for an answer", not Named.tell(sim, "a", now) and not Named.tell(sim, "a", now, "nowhere") and Named.step(sim, "a") == 2)
	check("an answer is kept, and they move", Named.tell(sim, "a", now, "there") and Named.chosen(sim, "a", "home") == "there" and Named.place_of(sim, "a") == "home")
	check("others can wait for how far it is, and for the answer", Deeds.met(sim, [{"neighbour": "a", "n": 3}, {"chose": "a:home", "is": "there"}]) and not Deeds.met(sim, [{"neighbour": "a", "n": 4}]) and not Deeds.met(sim, [{"chose": "a:home", "is": "here"}]) and not Deeds.met(sim, [{"chose": "b:home"}]))
	var days := int(sim.state.neighbours.a.days)
	for i in 5:
		Named.share(sim, "a", now + i)
	Named.share(sim, "b", now)
	check("a day counts once, and not with a stranger", int(sim.state.neighbours.a.days) == days and not sim.state.neighbours.has("b"))
	for id: String in ["b", "c"]:
		Named.tell(sim, id, now)
		Named.tell(sim, id, now + DAY)
		now += DAY
	check("three stories at once are enough", Named.arriving(sim, now + 9 * DAY) == "")
	Named.tell(sim, "a", now + DAY)
	check("once one is over there is room again", Named.is_over(sim, "a") and Named.ready(sim, "a", now + 9 * DAY).is_empty() and Named.arriving(sim, now + 9 * DAY) == "d")
	check("somebody without a turn never takes one", "own" not in Named.in_turn() and Named.tell(sim, "own", now))
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), now + 60)
	check("all of it is kept in a save", again.state.neighbours.hash() == sim.state.neighbours.hash() or Named.step(again, "a") == 4 and Named.chosen(again, "a", "home") == "there")
	again.state.neighbours.a = {"step": 2, "later": "kept"}
	again.state.neighbours.b = 5
	Named.ensure(again)
	check("a damaged one is mended, and what a later game wrote stays", Named.step(again, "a") == 2 and again.state.neighbours.a.choice == {} and again.state.neighbours.a.later == "kept" and not Named.is_met(again, "b"))
	again.state.erase("neighbours")
	check("a home from before any of them has met nobody", Named.arriving(again, now) == "a")
	Named._data = real
