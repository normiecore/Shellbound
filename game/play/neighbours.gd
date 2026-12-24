class_name NeighbourPlay
extends Node
## Talking to the animals with a name. For now only the least of it, until the real one is merged from the talk up close.

var game: Node
var cast: Array[Callable] = []
var talking_to := ""


func _init(main: Node) -> void:
	game = main


func talk(id: String, node: Node3D) -> void:
	var chapter := Named.ready(game.sim, id, game.clock.now())
	var lines: Array = Named.lines(game.sim, chapter) if not chapter.is_empty() else [Named.small_talk(game.sim, id)]
	if lines == [""]:
		lines = Named.about(id).get("before", ["~ ..."])
	talking_to = id
	game.close.talk(node, Named.about(id).name, lines, func() -> void: Named.tell(game.sim, id, game.clock.now()), {"who": id, "ended": func() -> void: talking_to = ""})
