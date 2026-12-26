class_name VisitPart
extends Node
## One thing friends do together, in a file of its own. together.gd makes them, and tells each what is going on.
## `told` hears only what no other part has taken, and what other phones say in it can be anything at all.

var game: Node
var visit: Together


func _init(together: Together) -> void:
	visit = together
	game = together.game


## Once, when the game opens.
func build() -> void:
	pass


## I have opened my home, or I am standing in a friend's.
func began() -> void:
	pass


## The visit is over, however it ended. Everything that belongs to it goes.
func ended() -> void:
	pass


func came(_id: String) -> void:
	pass


func went(_id: String) -> void:
	pass


## The player has gone into a room, or out of one.
func moved_place() -> void:
	pass


## Every frame of a visit.
func step(_dt: float) -> void:
	pass


## A touch during a visit. True if it was for this part.
func tap(_at: Vector2) -> bool:
	return false


## Somebody's phone says `what`. True if this part knows it.
func told(_id: String, _what: String, _with: Dictionary) -> bool:
	return false


## A thing in the home here has been touched, also when the player is alone. True if this part deals with it.
func use(_thing: Dictionary) -> bool:
	return false


## Somebody has said a set phrase ("me" is the player), after it is shown.
func spoke(_id: String, _what: String) -> void:
	pass


## Somebody has made a gesture ("me" is the player). `with` is who they answer, or "".
func moved(_id: String, _what: String, _with: String) -> void:
	pass
