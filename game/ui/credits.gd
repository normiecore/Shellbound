class_name Credits
extends ColorRect
## Who else's work is in the game, and the notices their licences ask for. A page to scroll, with one way out.
## Given other `pieces`, each [words, size], it shows those instead, as for the privacy page.

const CREAM := Color("fdf6e6")
const THREAD := Color("f2d28b")

signal left

var _scroll := ScrollContainer.new()
var _back: Button
var _text := VBoxContainer.new()
var _to_come := []  ## Pieces further down than anybody has read. They are laid out over the next frames.


func _init(back: Button, safe: Vector2, pieces := []) -> void:
	color = Color(Color("0d2230"), 0.97)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var edge := MarginContainer.new()
	edge.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: Array in [["left", 26], ["right", 26], ["top", int(safe.x) + 16], ["bottom", int(safe.y) + 6]]:
		edge.add_theme_constant_override("margin_" + side[0], side[1])
	add_child(edge)
	var column := VBoxContainer.new()
	edge.add_child(column)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_back = back
	column.add_child(back)
	back.pressed.connect(left.emit)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.add_theme_constant_override("separation", 10)
	_scroll.add_child(_text)
	_to_come = pieces.duplicate() if not pieces.is_empty() else _pieces()
	_lay_out(6)


func _process(_dt: float) -> void:
	_lay_out(2)


func _lay_out(some: int) -> void:
	for piece: Array in _to_come.slice(0, some):
		_text.add_child(_words(piece[0], piece[1]))
	_to_come = _to_come.slice(some)


func _words(what: String, size: int) -> Label:
	var l := Label.new()
	l.text = what
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	if size > 15:
		l.add_theme_font_override("font", Paper.font("Alegreya", 700))
	l.add_theme_font_size_override("font_size", Paper.pt(size))
	l.add_theme_color_override("font_color", THREAD if size > 15 else Color(CREAM, 0.9))
	return l


## Licence texts come with line ends for a wide screen. Only the gaps between paragraphs are kept.
static func _flow(text: String) -> String:
	var single := RegEx.create_from_string("(?<=\\S)[ \\t]*\\r?\\n[ \\t]*(?=\\S)")
	var ruled := RegEx.create_from_string("(?m)^[-=]{5,}[ \\t]*$").sub(text, "", true)
	return single.sub(ruled.strip_edges(), " ", true)


static func _pieces() -> Array:
	var all := [
		["Made with Godot", 26],
		[GameName.text() + " runs on Godot Engine, which is free and made by people all over the world. godotengine.org", 15],
		[_flow(Engine.get_license_text().replace("(see AUTHORS.md).\n", "(see AUTHORS.md).\n\n")), 13],
		["Lettering", 22],
		["The words are set in Alegreya and Nunito, both free to use.", 15],
	]
	for font: String in ["Alegreya", "Nunito"]:
		all.append([_flow(FileAccess.get_file_as_string("res://fonts/%s-OFL.txt" % font)), 13])
	all.append(["Sound", 22])
	all.append(["The music, the animals and many of the other sounds were made for this game. The rest began as sounds that people have given away freely.", 15])
	all.append(["Sounds by Leon Lin, from earshot (github.com/Leonxlnx/earshot), many of them made from public domain recordings by Joseph Sardin (BigSoundBank), Kenney, Andre_Desartistes, BenjaminNelan, CJspellsfish, dslrguide, KenRT, mhtaylor67, Mrguff, rombart, Stu5748, thatkellytrna, yossirafa100 and others.", 15])
	all.append([_flow(FileAccess.get_file_as_string("res://audio/earshot-LICENSE.txt")), 13])
	all.append(["The piano is the Salamander Grand Piano by Alexander Holm, and the harp and the nylon guitar are from tonejs-instruments (github.com/nbrosowsky/tonejs-instruments). Both are used under CC BY 3.0 (creativecommons.org/licenses/by/3.0), trimmed, retuned and softened for this game.", 15])
	all.append(["The flute, strings, horn, reeds, celesta and double bass are from the MuseScore General soundfont.", 15])
	all.append([_flow(FileAccess.get_file_as_string("res://audio/soundfont-LICENSE.txt")), 13])
	all.append(["Public domain recordings by ahriik, amholma, conleec, Fission9, FlatHill, joseph.larralde, Kragnour, leonelmail, loopbasedmusic, Nox_Sound, PhilllChabbb, sengjinn and soundrecorder7, all from Freesound, and from the Versilian Community Sample Library. Public domain sounds by Wyzowl (SFX Kit).", 15])
	all.append(["Also inside Godot", 22])
	for part: Dictionary in Engine.get_copyright_info():
		var lines: Array[String] = [part.name]
		for p: Dictionary in part.parts:
			for who: String in p.copyright:
				lines.append("© " + who)
			lines.append("Licence: " + p.license)
		all.append(["\n".join(lines), 13])
	all.append(["The licences in full", 22])
	var licences := Engine.get_license_info()
	for id: String in licences:
		all.append([id, 17])
		all.append([_flow(licences[id]), 13])
	return all
