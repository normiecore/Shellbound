class_name Door
extends RefCounted
## The way in and out: everything the visits need from Apple, and nothing else. The rest of the game only knows that
## somebody has come, has gone or has said something. If Game Center turns out to behave otherwise, it changes here.

const LOOK_AGAIN := 15.0  ## Guests with one code can find each other before the host. After this long they look again.
const SAY_BYE := 0.8  ## Seconds the last words get before the line is cut.
const SETTLE := 4.0  ## And when a present has not been answered yet.
const CALLED_OFF := 2  ## Apple's number for a search that was cancelled.

signal ready_to_host
signal came(id: String, name: String)
signal went(id: String)
signal heard(from: String, text: String)
signal asked_over  ## An invite was accepted, in the game or from outside it.
signal trouble(what: String)

var apple: Node
var code := 0
var _want := ""
var _signed_in := false
var _leave_in := -1.0
var _look_in := -1.0
var _apart := 0.0


func attach(to: Node) -> void:
	apple = to
	if apple:
		apple.happened.connect(_on_apple)


func can() -> bool:
	return apple != null


## So that an invite can be accepted at any time. Asked of players who have already used this, because it may show
## Apple's own page.
func listen() -> void:
	if can() and not _signed_in and _want == "":
		_start("")


func open_home() -> void:
	code = randi_range(100000, 999999)
	_start("host")


func visit(their_code: int) -> void:
	code = their_code
	_start("visit")


func _start(what: String) -> void:
	_cut()
	_want = what
	if _signed_in:
		_go_on()
	elif not can() or not apple.ask("start"):
		_want = ""
		if what != "":
			trouble.emit("no_apple")


func _go_on() -> void:
	var what := _want
	_want = ""
	match what:
		"host": ready_to_host.emit()
		"visit": apple.ask("code", {"group": code, "max": Party.MOST})


func invite() -> void:
	apple.ask("invite", {"max": Party.MOST})


## Lets in whoever types the code, and opens the share sheet with it.
func share() -> void:
	apple.ask("code", {"group": code, "max": Party.MOST})
	apple.ask("share", {"text": Friends.say("share", {"code": code_text()})})


func code_text() -> String:
	return "%03d %03d" % [code / 1000, code % 1000]


func send(to: String, sure: bool, text: String) -> void:
	apple.ask("send", {"to": to, "sure": sure, "text": text})


## `wait` is longer when somebody may still have something to answer.
func leave(wait := SAY_BYE) -> void:
	_want = ""
	_look_in = -1.0
	_leave_in = wait


func _cut() -> void:
	if _leave_in >= 0.0:
		_leave_in = -1.0
		apple.ask("leave")


## `lost` is whether there are only other guests here.
func step(dt: float, lost: bool) -> void:
	if _leave_in >= 0.0:
		_leave_in -= dt
		if _leave_in < 0.0:
			apple.ask("leave")
	_apart = _apart + dt if lost and code > 0 else 0.0
	if _apart > LOOK_AGAIN:
		_apart = 0.0
		_look_in = randf_range(1.0, 4.0)  # Not all at the same moment.
		apple.ask("leave")
	if _look_in >= 0.0:
		_look_in -= dt
		if _look_in < 0.0:
			apple.ask("code", {"group": code, "max": Party.MOST})


func _on_apple(e: Dictionary) -> void:
	match e.get("e"):
		"signed_in":
			_signed_in = true
			if e.get("allowed", true) or _want == "":
				_go_on()
			else:
				_want = ""
				trouble.emit("no_apple")
		"sign_in_failed":
			if _want != "":
				_want = ""
				trouble.emit("no_apple")
		"accepted":
			code = 0
			asked_over.emit()
			_look_in = -1.0
			_leave_in = -1.0  # Apple lets go of the old match when the new one begins. To leave now would be to leave that.
		"joined": came.emit(str(e.id), str(e.name))
		"left": went.emit(str(e.id))
		"heard": heard.emit(str(e.from), str(e.text))
		"looking_failed" when e.get("domain", "") == "GKErrorDomain" and int(e.get("code", 0)) == CALLED_OFF:
			pass  # We stopped looking ourselves, perhaps to look for somebody else.
		"looking_failed", "failed": trouble.emit("not_found")
