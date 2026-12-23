class_name Postcards
extends Node
## Postcards: framing the garden, a beach or the whole crab through a card, or a picture of one small crab, then
## sending it through the phone's own share sheet. The card itself is ui/postcard.gd and the screen ui/postcard_page.gd.
## Nothing leaves the phone unless the player picks where to send it.

const SHARP := 3.5  ## Pixels for each unit of the card, so a card is 1260 by 1680.
static var FILE := "user://%s postcard.jpg" % GameName.text()

var game: Node
var page: PostcardPage
var framing := false  ## The world is being looked at through a card.
var sent := ""  ## Where the last one was written.
var _lines := []
var _line := 0
var _wave := 0.0
var _greeting := 0.0
var _busy := false
var _back := Callable()
var _crab_view: SubViewport
var _white := ColorRect.new()


func _init(main: Node) -> void:
	game = main


func _ready() -> void:
	if game.backup.apple:
		game.backup.apple.happened.connect(_on_apple)


func is_open() -> bool:
	return page != null


# --- Opening and closing ----------------------------------------------------------------------------------------------


## The world through a card, from wherever the player is.
func open() -> void:
	if page or game.mode not in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.PROW, game.Mode.SHORE]:
		return
	game.hud.close()
	game.hud.hush()
	game.hands.cancel()
	if game.walker.is_walking():  # Or they would get to wherever they were going and begin something in the picture.
		game.walker.stop()
	var words: Dictionary = game.words.postcards
	_lines = _filled(words.world if game.shore == null else words.shore, {"crab": game.crab_name()})
	page = _make(false)
	framing = true
	game.hud.framing = true
	game.hud.show_page(page)
	page.card.under = "%s, %s" % [_where(), _date(game.clock.now())]
	var fresh := _fresh_border()
	page.tell(words.fresh[fresh] if fresh != "" else words.frame)
	game.sim.mark_seen("postcard")
	_greeting = 0.7
	game.sound.effect("page", 1.0, 0.8)


## One small crab. `view` is a see-through picture of it that is always being drawn, and `turn` spins it.
func open_crab(view: SubViewport, turn: Callable, called: String, about: String, back: Callable) -> void:
	if page:
		return
	var words: Dictionary = game.words.postcards
	_lines = _filled(words.crab_named if called != "" else words.crab, {"name": called})
	page = _make(true)
	_crab_view = view
	_back = back
	page.card.backdrop = true
	page.card.picture = view.get_texture()
	page.card.under = about
	page.turned.connect(turn)
	page.tell(words.turn)
	game.hud.add_over(page)
	game.sim.mark_seen("postcard")
	game.sound.effect("page", 1.0, 0.8)


func _make(crab: bool) -> PostcardPage:
	var kept: Dictionary = game.sim.state.get("postcards", {})
	var ids := borders(game.sim)
	var made := PostcardPage.new(game.hud, ids, crab)
	made.card.border = kept.get("border", "plain") if kept.get("border", "") in ids else ids[0]
	_line = 0
	made.card.words = _lines[0]
	made.card.friend_code = game.together.neighbours.code_text()
	made.still = game.view.still
	made.words_touched.connect(_next_words)
	made.border_chosen.connect(_choose_border)
	made.wants.connect(_do)
	_white.color = Color("fffaf0")
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _white.get_parent():
		_white.get_parent().remove_child(_white)
	made.add_child(_white)
	return made


func close() -> void:
	if page == null:
		return
	page.remove_child(_white)
	page.queue_free()
	page = null
	_busy = false
	if _crab_view == null:
		game.get_viewport().msaa_2d = Viewport.MSAA_DISABLED
		framing = false
		game.hud.framing = false
		game.hud.show_dial(true)
		game.hud.show_page(null)
		if game.person.action == "wave":
			game.person.action = ""
	_crab_view = null
	var back := _back
	_back = Callable()
	if back.is_valid():
		back.call()


func _exit_tree() -> void:
	if _white.get_parent() == null:
		_white.queue_free()


## The borders this player has. Two come from places they have been.
static func borders(sim: Sim) -> Array:
	var out := ["plain", "waves", "rope", "shells", "stars"]
	if sim.been_to("green_pool"):
		out.append("ferns")
	if sim.state.get("berg", {}).get("since_utc") != null or sim.state.events.any(func(e: Dictionary) -> bool: return e.type == "berg"):
		out.append("ice")
	return out


## One of the found borders, the first time it is there to use.
func _fresh_border() -> String:
	var kept := _kept()
	for id: String in borders(game.sim).slice(5):
		if id not in kept.told:
			kept.told.append(id)
			game.sim.dirty = true
			return id
	return ""


func _kept() -> Dictionary:
	var state: Dictionary = game.sim.state
	if not state.has("postcards"):
		state.postcards = {"border": "plain", "told": []}
	return state.postcards


func _choose_border(id: String) -> void:
	page.card.border = id
	_kept().border = id
	game.sim.dirty = true
	game.sound.effect("tap", 1.0, 0.5)


func _next_words() -> void:
	_line = (_line + 1) % _lines.size()
	page.card.words = _lines[_line]
	game.sound.effect("tap", 1.1, 0.5)


static func _filled(lines: Array, words: Dictionary) -> Array:
	return lines.map(func(l: String) -> String:
		var line := l.format(words)
		return line.left(1).to_upper() + line.substr(1))


func _where() -> String:
	if game.sim.is_walking() and game.shore == null:
		return "Out along the coast"
	var place: String = game.ashore.part().place if game.shore else game.sim.state.crab.place
	return game.content.name_of(place)


static func _date(at: float) -> String:
	var d := Time.get_date_dict_from_unix_time(int(at + GameClock.zone()))
	return "%d %s %d" % [d.day, CrabBook.MONTHS[d.month], d.year]


# --- While framing ----------------------------------------------------------------------------------------------------


func step(dt: float) -> void:
	if page:
		_white.color.a = page.flash() * page.flash()
	if not framing:
		return
	game.travel.touched()  # Nobody nods off while their picture is being taken.
	if game.mode in [game.Mode.HOME, game.Mode.LOOKING, game.Mode.SHORE] and not game.crab_is_moving():
		game.crab.look_at_point(game.view.global_position, 0.3)
	var person: PersonModel = game.person
	if _greeting > 0.0 and not game.walker.is_walking():
		_greeting -= dt
		if _greeting <= 0.0:
			wave()
	if _wave > 0.0:
		_wave -= dt
		if person.action == "wave":
			var away: Vector3 = game.view.global_position - person.global_position
			var face: float = atan2(away.x, away.z) - (person.get_parent() as Node3D).global_rotation.y
			person.rotation.y = lerp_angle(person.rotation.y, face, 1.0 - exp(-dt * 7.0))
			if _wave <= 0.0:
				person.action = ""


## Turns to whoever is holding the card and waves. Somebody sitting or lying down stays comfortable.
func wave() -> void:
	if game.person.action in ["", "wave"] and not game.walker.is_walking() and game.mode != game.Mode.PROW:
		game.person.action = "wave"
		_wave = 3.2


## A touch while framing: on yourself to wave, or on the ground to stand somewhere else. Nothing is picked up or used.
func tap(at: Vector2) -> void:
	if _busy or page.taken or not page.window().has_point(at):
		return
	if game.mode == game.Mode.PROW or game.mode == game.Mode.LOOKING:
		return
	if game.screen_gap(game.person.global_position + Vector3(0, 0.9, 0), at) < 34.0:
		wave()
		return
	var origin: Vector3 = game.view.project_ray_origin(at)
	var ray: Vector3 = game.view.project_ray_normal(at)
	var tile: Variant = game.ashore._tile_under(origin, ray)[0] if game.shore else game.home.tile_under(origin, ray)
	if tile == null:
		return
	if game.shore == null and not game.open_at_home(tile) or game.shore and not game.shore.can_walk(tile):
		return
	game.sound.play("step")
	game.walker.go([tile] as Array[Vector2i], false)
	_greeting = 0.25


# --- Taking and sending -----------------------------------------------------------------------------------------------


func _do(what: String) -> void:
	if _busy or page == null:  # Put away, though its buttons are there until the end of the frame.
		return
	match what:
		"back":
			game.sound.effect("tap", 1.0, 0.5)
			close()
		"take":
			await _take()
		"again":
			game.sound.effect("tap", 1.0, 0.5)
			page.card.picture = null
			page.again()
			game.get_viewport().msaa_2d = Viewport.MSAA_DISABLED
			framing = true
			game.hud.show_dial(true)
			page.tell(game.words.postcards.frame)
		"send":
			await _send()


func _take() -> void:
	_busy = true
	var here := page
	var picture: Image = await _photograph(page.window())
	if page != here:  # Put away while the picture was being drawn.
		return
	_busy = false
	page.card.picture = ImageTexture.create_from_image(picture) if picture else PlaceholderTexture2D.new()
	page.take()
	game.get_viewport().msaa_2d = Viewport.MSAA_4X  # The card lies at a slant now.
	game.hud.show_dial(false)
	framing = false  # The world goes on behind the card, and is no longer turned by touches.
	page.tell(game.words.postcards.taken)
	game.sound.effect("knock", 1.5, 0.5)
	game.buzz(0.3)


## Draws the part of the world in the window again, as sharp as the card that is sent. The screen's own picture is not
## sharp enough to enlarge.
func _photograph(window: Rect2) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var shown: Vector2 = game.get_viewport().get_visible_rect().size
	var view: Camera3D = game.view
	var shot := SubViewport.new()
	shot.size = Vector2i((Postcard.WINDOW.size * SHARP).round())
	shot.msaa_3d = game.look.stage.msaa_3d  # The same as the screen, so that the phone has nothing new to prepare.
	shot.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(shot)
	var camera := Camera3D.new()
	shot.add_child(camera)
	camera.environment = view.environment
	camera.global_transform = view.get_camera_transform()
	var half := view.near * tan(deg_to_rad(view.fov) * 0.5)
	var middle := window.get_center() / shown * 2.0 - Vector2.ONE
	camera.set_frustum(2.0 * half * window.size.y / shown.y, Vector2(middle.x * half * shown.x / shown.y, -middle.y * half), view.near, view.far)
	camera.make_current()
	await RenderingServer.frame_post_draw
	var picture := shot.get_texture().get_image()
	shot.queue_free()
	return picture


## The whole card as a picture.
func compose() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var stand := SubViewport.new()
	stand.size = Vector2i(Postcard.CARD * SHARP)
	stand.size_2d_override = Vector2i(Postcard.CARD)
	stand.size_2d_override_stretch = true
	stand.disable_3d = true
	stand.msaa_2d = Viewport.MSAA_4X
	stand.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(stand)
	var copy := Postcard.new()
	for what: String in ["border", "words", "under", "friend_code", "picture", "backdrop"]:
		copy.set(what, page.card.get(what))
	stand.add_child(copy)
	await RenderingServer.frame_post_draw
	var out := stand.get_texture().get_image()
	stand.queue_free()
	if out:
		out.convert(Image.FORMAT_RGB8)
	return out


func _send() -> void:
	_busy = true
	var here := page
	var card: Image = await compose()
	if page != here:
		return
	_busy = false
	game.sound.effect("page", 1.1, 0.8)
	if card and card.save_jpg(FILE, 0.92) != OK:
		page.tell(game.words.postcards.trouble)
		return
	sent = ProjectSettings.globalize_path(FILE)
	if game.backup.apple and game.backup.apple.ask("share", {"image": sent}):
		return
	if OS.has_feature("web") and card:
		JavaScriptBridge.download_buffer(card.save_jpg_to_buffer(0.92), GameName.text() + " postcard.jpg", "image/jpeg")
		page.tell(game.words.postcards.saved)


func _on_apple(event: Dictionary) -> void:
	if event.e == "shared" and event.get("done", false):
		if page:
			page.tell(game.words.postcards.sent)
	elif event.e == "share_failed" and page:
		page.tell(game.words.postcards.trouble)
