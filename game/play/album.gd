class_name AlbumPlay
extends Node
## Funny moments: who is in the middle of one, keeping them at it while a card is held up, and what becomes of the picture.
## The rules are in core/album.gd, the words in data/album.json, and drawing one again is in ui/album_view.gd.

var game: Node


func _init(main: Node) -> void:
	game = main


## The picture of a card as it is on this phone, or null if it has to be drawn again.
func picture(card: Dictionary) -> Texture2D:
	var file := file_of(card)
	var image := Image.load_from_file(file) if FileAccess.file_exists(file) else null
	return ImageTexture.create_from_image(image) if image else null


# --- STUB of step 3, for pictures in frames. Step 1 has the real one: drop this. ---
## Has the picture of a card drawn again, and hands it over once it is there, or null.
func want(_card: Dictionary, ready_: Callable) -> void:
	ready_.call(null)
# --- end of the stub ---


func file_of(card: Dictionary) -> String:
	return "%s_album/%s_%d_%d.jpg" % [game.save_file.path.get_basename(), game.sim.state.save_id, int(card.uid), int(card.t)]
