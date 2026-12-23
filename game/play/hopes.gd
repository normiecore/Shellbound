class_name HopePlay
extends Node
## The page of things to look forward to, and a word from Nipper when one has come true. The rules are in core/hopes.gd.

var game: Node
var page: HopePage


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	game.sim.happened.connect(func(kind: String, hope: String) -> void:
		if kind == "hope":
			game.nipper.later(game.words.hopes["true"][Hopes.kind_of(hope)]))


func open_page() -> void:
	game.sim.mark_seen("hopes")
	game.hud.close()
	game.sound.effect("page", 1.0, 0.8)
	page = HopePage.new(game.crabs, game.hud._safe)
	game.crabs.book = page
	game.hud.show_page(page)
