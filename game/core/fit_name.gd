class_name FitName
extends RefCounted
## Whether a name somebody typed may be shown to somebody else. Asked on the phone that sends it and again on the one that
## gets it, because the other phone can't be taken at its word. It can't catch everything, so a name can be reported too.

const LOOKS_LIKE := {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "@": "a", "$": "s", "!": "i", "|": "i",
	"а": "a", "е": "e", "о": "o", "р": "p", "с": "c", "у": "y", "х": "x", "і": "i", "к": "k", "в": "b", "т": "t", "м": "m", "н": "h",
	"à": "a", "á": "a", "â": "a", "ä": "a", "ã": "a", "å": "a", "ç": "c", "è": "e", "é": "e", "ê": "e", "ë": "e", "ì": "i", "í": "i", "î": "i", "ï": "i",
	"ñ": "n", "ò": "o", "ó": "o", "ô": "o", "ö": "o", "õ": "o", "ø": "o", "ù": "u", "ú": "u", "û": "u", "ü": "u", "ý": "y", "ÿ": "y"}

static var _rude: Dictionary = _read()


static func _read() -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/not_names.json"))
	return {"inside": data.inside.map(_turned), "whole": data.whole.map(_turned)}


static func _turned(word: String) -> String:
	var out := ""
	for letter: String in word:
		out += String.chr((letter.unicode_at(0) - 97 + 13) % 26 + 97)
	return out


static func is_fit(name: String) -> bool:
	return name != "" and name == Friends.tidy_call(name) and _has_letters(name) and not _is_address(name) and not _is_rude(name)


static func _has_letters(name: String) -> bool:
	for letter: String in name:
		if letter.to_upper() != letter.to_lower() or letter.unicode_at(0) > 0x2FF:
			return true
	return false


## Something to find a person by outside the game: a web page, an email address or a phone number.
static func _is_address(name: String) -> bool:
	var plain := name.to_lower()
	for part: String in ["@", "/", "www", "http", ".com", ".net", ".org", " dot ", " at ", "#"]:
		if part in plain:
			return true
	var digits := 0
	for i in plain.length():
		digits += int(plain[i].is_valid_int())
		if plain[i] in "." and i > 0 and i < plain.length() - 1 and plain[i + 1] != " ":
			return true
	return digits > 4


static func _is_rude(name: String) -> bool:
	var words := PackedStringArray([""])
	for letter: String in name.to_lower():
		var as_: String = LOOKS_LIKE.get(letter, letter)
		if as_ >= "a" and as_ <= "z" and as_.length() == 1:
			words[-1] += as_
		elif words[-1] != "":
			words.append("")
	var run := "".join(words)
	for each: String in [run, _once(run)]:  # Also spread out, and with letters drawn out.
		if _rude.inside.any(func(w: String) -> bool: return w in each):
			return true
	words.append(run)
	for w: String in words:
		if w in _rude.whole or _once(w) in _rude.whole or w.trim_suffix("s") in _rude.whole:
			return true
	return false


## Every letter that stands twice or more in a row, once.
static func _once(word: String) -> String:
	var out := ""
	for letter: String in word:
		if not out.ends_with(letter):
			out += letter
	return out
