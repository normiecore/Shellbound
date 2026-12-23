class_name GameName
extends RefCounted
## What the game is called, wherever the game says it. It is `config/name` in project.godot and nowhere else: words in
## data/ write {game}.


static func text() -> String:
	return ProjectSettings.get_setting("application/config/name")


static func put_in(words: String) -> String:
	return words.replace("{game}", text())
