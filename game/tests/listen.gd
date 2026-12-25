extends SceneTree
## Records what the game would really play, with nothing in the scene but its sound. tools/sound/listen.py starts it, in a
## small project of its own, and tells it what to do; it measures the recording afterwards.
##   godot ... -s res://tests/listen.gd -- PLAN.json OUT.f32 LOG.json

var sound: Sound
var plan: Dictionary
var ear := AudioEffectCapture.new()
var out: FileAccess
var log_: Array = []
var now := 0.0
var _piece := ""
var _walks := 0.0
var _step_at := 0.0
var _left := false
var kept := {}  ## Lasting sounds: name to [loudness, until when].


func _initialize() -> void:
	var given := OS.get_cmdline_user_args()
	plan = JSON.parse_string(FileAccess.get_file_as_string(given[0]))
	out = FileAccess.open(given[1], FileAccess.WRITE)
	seed(int(plan.get("seed", 1)))
	OS.set_environment("SEED", str(int(plan.get("seed", 1))))
	sound = Sound.new()
	root.add_child(sound)
	ear.buffer_length = 4.0
	AudioServer.add_bus_effect(0, ear)  # Last on the way out, so it hears what the speaker would.
	sound.small.started.connect(note.bind("small"))
	sound.nature.started.connect(note.bind("nature"))
	sound.heard.connect(func(what: String, words: String) -> void: log_.append([now, "words", what, words, 1.0, 0.0]))
	if sound.music.has_signal("sounded"):
		sound.music.connect("sounded", func(voice: String, midi: int, _at: float, loud: float) -> void:
			note(voice, str(midi), 1.0, linear_to_db(maxf(0.001, loud)), "music"))
	for key: String in ["rain", "wind", "resting", "others", "on", "music_on"]:
		if plan.has(key):
			sound.set(key, plan[key])
	await record()
	var f := FileAccess.open(given[2], FileAccess.WRITE)
	f.store_string(JSON.stringify({"rate": AudioServer.get_mix_rate(), "lost": ear.get_discarded_frames(), "played": log_}))
	f.close()
	out.close()
	quit()


func note(what: String, file: String, pitch: float, db: float, part: String) -> void:
	log_.append([now, part, what, file, pitch, db])


func record() -> void:
	var began := Time.get_ticks_usec()
	var film: bool = plan.get("film", false)
	var todo: Array = plan.get("do", [])
	var frame := 0
	while now < plan.seconds:
		while not todo.is_empty() and todo[0][0] <= now:
			act(todo.pop_front())
		for what: String in kept:
			if now < kept[what][1]:
				sound.keep(what, kept[what][0])
		if plan.get("place", "") != "":
			sound.set_scene(plan.place, plan.get("light", "day"), plan.get("walking", false))
		if now < _walks and now >= _step_at:
			_step_at = now + 0.34
			_left = not _left
			sound.small.foot(Surroundings.FEET[int(_left)])
		piece()
		await process_frame
		frame += 1
		now = frame / 60.0 if film else (Time.get_ticks_usec() - began) / 1000000.0
		listen()


## Which piece of music begins, and when one is over.
func piece() -> void:
	var name: String = sound.music.now_playing() if sound.music.has_method("now_playing") else ""
	if name != _piece:
		_piece = name
		note(name if name != "" else "(rest)", "", 1.0, 0.0, "piece")


func listen() -> void:
	var n := ear.get_frames_available()
	if n > 0:
		out.store_buffer(ear.get_buffer(n).to_byte_array())


## [when, what to do, ...]
func act(a: Array) -> void:
	match a[1]:
		"play": sound.play(a[2])
		"effect": sound.effect(a[2], a[3] if a.size() > 3 else 1.0, a[4] if a.size() > 4 else 1.0)
		"keep": kept[a[2]] = [a[3] if a.size() > 3 else 1.0, now + (a[4] if a.size() > 4 else 3.0)]
		"shimmer": sound.shimmer(a[2])
		"place", "light", "walking": plan[a[1]] = a[2]
		"alive": sound.nature.alive = {"leaves": 1.0, "birds_far": 1.0, "bees": 1.0, "frogs_far": 1.0, "insects_dusk": 1.0} if a[2] is String else a[2]  # A home full of everything, or as told.
		"beyond": sound.nature.beyond = a[2]
		"feet":  # Somebody walks: on what, and for how long.
			sound.small.ground = a[2]
			_walks = now + (a[3] if a.size() > 3 else 5.0)
		"file": play_file(a[2], a[3], a[4])
		_: sound.set(a[1], a[2])


## One file as it is, through the bus it belongs to, to compare with what went in.
func play_file(path: String, bus: String, from: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = bus
	root.add_child(p)
	p.play(from)
	note(path, path, 1.0, 0.0, "file")
