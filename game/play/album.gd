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


func file_of(card: Dictionary) -> String:
	return "%s_album/%s_%d_%d.jpg" % [game.save_file.path.get_basename(), game.sim.state.save_id, int(card.uid), int(card.t)]
