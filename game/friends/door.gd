class_name Door
extends RefCounted
## The way in and out: everything the visits need from Apple, and nothing else. The rest of the game only knows that
## somebody has come, has gone or has said something. If Game Center turns out to behave otherwise, it changes here.
## Nobody is told of before the gate has let them in. See gate.gd.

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
signal knocked(id: String, name: String)  ## Somebody is waiting to be let in.

var apple: Node
var gate := Gate.new()
var code := ""  ## The one friends type, or "" when somebody was asked over.
var _want := ""
var _signed_in := false
var _leave_in := -1.0
var _look_in := -1.0
var _apart := 0.0


func _init() -> void:
	gate.post = send
	gate.let_in.connect(func(id: String, name: String) -> void: came.emit(id, name))
	gate.knocked.connect(func(id: String, name: String) -> void: knocked.emit(id, name))
	gate.sent_home.connect(func(id: String) -> void: went.emit(id))
	gate.refused.connect(_refused)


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
	code = Gate.new_code()
	gate.begin(true, code)
	_start("host")


func visit(their_code: String) -> void:
	code = their_code
	gate.begin(false, code)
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
		"visit": _look()


func _look() -> void:
	apple.ask("code", {"group": Gate.group_of(code), "max": Party.MOST})


func invite() -> void:
	apple.ask("invite", {"max": Party.MOST})


## Whoever types the code can knock from now on. Opens the share sheet with it.
func share() -> void:
	_look()
	apple.ask("share", {"text": Friends.say("share", {"code": code_text()})})


func code_text() -> String:
	return Gate.written(code)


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
		gate.left()


## Another home had the same number at Apple. We leave its place free and look again for ours.
func _refused(why: String) -> void:
	if why == "not_found" and code != "":
		_look_later()
	else:
		trouble.emit(why)


func _look_later() -> void:
	_apart = 0.0
	_look_in = randf_range(1.0, 4.0)  # Not all at the same moment.
	apple.ask("leave")
	gate.left()


## `lost` is whether a guest is still without a host.
func step(dt: float, lost: bool) -> void:
	gate.step(dt)
	if _leave_in >= 0.0:
		_leave_in -= dt
		if _leave_in < 0.0:
			apple.ask("leave")
			gate.left()
	_apart = _apart + dt if lost and code != "" and not gate.is_alone() and not gate.is_expected() else 0.0
	if _apart > LOOK_AGAIN:
		_look_later()
	if _look_in >= 0.0:
		_look_in -= dt
		if _look_in < 0.0:
			_look()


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
			code = ""
			gate.begin(false, "")
			asked_over.emit()
			_look_in = -1.0
			_leave_in = -1.0  # Apple lets go of the old match when the new one begins. To leave now would be to leave that.
		"joined": gate.met(str(e.id), str(e.name))
		"left":
			var known := gate.knows(str(e.id))
			gate.gone(str(e.id))
			if known:
				went.emit(str(e.id))
		"heard":
			if gate.is_for_me(str(e.text)) or not gate.knows(str(e.from)) and str(e.from) not in gate.before:
				gate.hear(str(e.from), str(e.text))
			else:
				heard.emit(str(e.from), str(e.text))
		"looking_failed" when e.get("domain", "") == "GKErrorDomain" and int(e.get("code", 0)) == CALLED_OFF:
			pass  # We stopped looking ourselves, perhaps to look for somebody else.
		"looking_failed", "failed": trouble.emit("not_found")
