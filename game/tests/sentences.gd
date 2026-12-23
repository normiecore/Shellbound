extends RefCounted
## Finds what is wrong with a finished sentence: a gap that was never filled, "a arbour", "1 things", "at The Green Pool".
## Used by the tests that walk everything the game can say, so words added later are read as well.

const WRONG := {
	"[{}]|%[sd]": "a gap was not filled",
	"  ": "two spaces",
	"[—–]": "a dash",
	"(?i)shellbound": "the old name",
	"\\bnull\\b|Covered crate": "something the game does not know",
	"\\b[Aa] (?!one\\b|us)[aeiouAEIOU]": "a where it should be an",
	"\\b[Aa]n [^aeiouhAEIOUH]": "an where it should be a",
	"\\b(?i:a|an|that(?! needs)|this|another) (?:(?!the\\b)[\\w'-]+ )*(?<!of )(steps|boots|lanterns|greens|cakes|dungarees)\\b": "one of what is many",
	"\\b(?i:some) [\\w' -]*(tree|palm)\\b": "some of what is one",
	"\\bis some [\\w -]*(cakes|bananas|greens|sweets|chips|fritters|skewers|chews|jellies|parcels)\\b": "is before what is many",
	"\\b(flowers|berries|greens|roots|limes|cones|sprigs|bananas)\\b.*\\b(eats|puts|holds) it\\b(?! all)": "it for what is many",
	"\\b1 (?!of |more |is |was |to |%)[a-z]+s\\b|\\b1 [\\w ]+ are\\b": "one of what is many",
	"\\b(\\d+) of (the )?\\1\\b": "all of it, told as if some were missing",
	"\\b0 (?!of \\d)[a-z]": "none of something",
	"\\b(was|were|saved|planted|made) (\\d+ (January|February|March|April|May|June|July|August|September|October|November|December)|[A-Z]\\w+day)\\b": "a day without its on",
	"[a-z][.?!] [a-z]": "a small letter to begin a sentence",
	"(?i)\\b(\\w+) \\1\\b": "a word twice",
	"[a-z,] The ": "a large letter inside a sentence",
	" [,.?!]|[,.?!][,.?!](?<!\\.\\.)": "a stray stop",
}

static var _rules := {}


## What is wrong with a sentence, or "". `name` is what somebody has called their crab, which may be anything at all.
## A few words on a button or in a list need no stop at the end: `whole` is false for those.
static func flaw(text: String, name := "", whole := true) -> String:
	if name != "":
		text = text.replace(name.left(1).to_upper() + name.substr(1), "Biscuit").replace(name, "Biscuit")
	for line: String in text.split("\n"):
		for rule: String in WRONG:
			if not _rules.has(rule):
				_rules[rule] = RegEx.create_from_string(rule)
			if (_rules[rule] as RegEx).search(line):
				return WRONG[rule]
	if text.strip_edges() != text or text == "":
		return "nothing, or space round the outside"
	if text.left(1) != text.left(1).to_upper():
		return "a small letter to begin with"
	if whole and text.right(1) not in [".", "?", "!"]:
		return "no stop at the end"
	return ""
