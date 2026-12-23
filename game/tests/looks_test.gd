extends SceneTree
## How somebody looks: nonsense from another phone does no harm, a home without looks shows the usual person, and what is chosen
## on the page is saved, shown and there again the next time.

var bad := 0


func _initialize() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	_nonsense()
	print("Looks test: %s" % ("all good" if bad == 0 else "%d things wrong" % bad))
	quit(int(bad > 0))


func ok(what: String, fine: bool) -> void:
	if not fine:
		bad += 1
		print("  WRONG: " + what)


func _nonsense() -> void:
	var long := []
	long.resize(5000)
	long.fill("glasses")
	var odd := [null, 3, "bob", [], {}, {"skin": "x", "hair": 4, "shade": [], "eyes": {}, "extras": "glasses"}, {"skin": -1}, {"skin": 99}, {"skin": INF}, {"skin": NAN},
		{"skin": 1e300}, {"hair": "nothing like it"}, {"hair": "x".repeat(100000)}, {"extras": [null, 7, {}, ["glasses"], "hat"]}, {1: 2, null: 3, "more": long}]
	for each: Variant in odd:
		ok("%s gives the usual looks" % str(each).left(60), HeadModels.tidy(each) == HeadModels.USUAL)
	ok("the list of extras is short", HeadModels.tidy({"extras": long}).extras == ["glasses"])
	ok("the usual looks are never changed", HeadModels.tidy({"skin": 5.0, "extras": ["glasses"]}).skin == 5 and HeadModels.USUAL.skin == 0 and HeadModels.USUAL.extras.is_empty())
	for style: String in HeadModels.STYLES:
		var looks := {"skin": 3, "hair": style, "shade": "sea", "eyes": "blue", "extras": ["freckles", "glasses"]}
		ok("%s is kept as it is" % style, HeadModels.tidy(looks) == looks and HeadModels.tidy(JSON.parse_string(JSON.stringify(looks))) == looks)
		ok("%s is small enough to send" % style, JSON.stringify(looks).length() < 160)
		for part: Array in HeadModels.parts(looks, true):
			ok("%s is all there" % style, part[0] is Mesh and (part[0] as Mesh).get_surface_count() > 0)
