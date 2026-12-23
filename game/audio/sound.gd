class_name Sound
extends Node
## Sea, river, night insects, small noises and a little quiet music. Files come from tools/make_sounds.py.
## Ask for anything by name: play("tap"), effect("clink", 1.2, 0.5), keep("fire", 0.6). A name with no file yet is
## passed over in silence, so a moment can be written before its sound is made.

const LOOPS := ["sea", "river", "night", "walking"]
## How often two of the same sound may play, in seconds.
const GAP := {"step": 0.12, "tap": 0.08, "crab": 0.8, "chirp": 0.4}
## Semitones above the C of the note file. Each bar is a low note followed by the notes picked over it.
const TUNES := {
	"day": [[-7, 5, 9, 12, 16], [-3, 4, 9, 12, 14], [-10, 2, 5, 9, 12], [-5, 2, 7, 11, 14]],
	"dawn": [[-12, 4, 7, 11, 14], [-8, 2, 7, 11, 16], [-7, 4, 9, 12, 16], [-7, 0, 5, 9, 14]],
	"dusk": [[-3, 4, 7, 12, 14], [-7, 0, 4, 9, 12], [-12, 4, 7, 12, 14], [-5, 2, 7, 9, 14]],
	"night": [[-10, 0, 5, 9, 16], [-3, 0, 4, 7, 14], [-7, 0, 4, 7, 12], [-12, 2, 7, 11, 14]],
}
const BAR := 3.2  ## Seconds.

var on := true:
	set(value):
		on = value
		AudioServer.set_bus_mute(0, not on)
var others := false  ## Something else is playing on the phone, such as the news. Our music waits, and the sea goes on quietly.
var resting := 0.0  ## 0 up and about, 1 settled down to rest: less music, a closer sea, nothing sudden.
var rain := 0.0  ## How much rain there is to hear, 0 to 1.
var wind := 0.0  ## How much wind there is to hear, 0 to 1.
var _files := {}
var _loops := {}
var _want := {}
var _kept := {}  ## When each lasting sound was last asked for.
var _last := {}
var _spare: Array[AudioStreamPlayer] = []
var _light := "day"
var _score: Array = []  ## Notes still to come: [when, file, semitones, loudness].
var _time := 0.0
var _next_tune := 9.0


func _ready() -> void:
	for file in ["sea", "river", "night", "walking", "tap", "step", "page", "water", "grow", "pick", "plant", "place", "make", "crab", "rumble", "chirp", "dig", "arrive", "whale", "note", "pad", "knock", "rope", "cloth", "clay", "scoop"]:
		_files[file] = load("res://audio/files/%s.wav" % file)
	for file: String in LOOPS:
		var stream: AudioStreamWAV = _files[file]
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_linear = 0.0
		add_child(p)
		_loops[file] = p
		_want[file] = 0.0
	for i in 14:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_spare.append(p)


func has(what: String) -> bool:
	return _files.has(what)


## Is there music just now? For whoever sways along.
func tune_playing() -> bool:
	return not _score.is_empty()


func play(what: String) -> void:
	if not _files.has(what) or _time - _last.get(what, -9.0) < GAP.get(what, 0.05):
		return
	_last[what] = _time
	_start(what, randf_range(0.95, 1.06) if what in ["step", "tap", "pick", "place", "plant", "crab", "chirp", "water"] else 1.0, 1.0)


## The same few recordings do for many things at different pitches.
func effect(what: String, pitch := 1.0, loud := 1.0) -> void:
	if _files.has(what):
		_start(what, pitch, loud)


## Something that goes on, such as a fire. Ask again every frame while it lasts: it fades by itself soon after the asking stops,
## so it can never be left on.
func keep(what: String, loud := 1.0) -> void:
	if _loops.has(what):
		_want[what] = loud
		_kept[what] = _time


## The voice of an animal, by its name. Nothing happens for one whose voice isn't made yet.
func creature(id: String, loud := 1.0, pitch := 1.0) -> void:
	effect("creature_" + id, pitch, loud)


func set_scene(place: String, light: String, walking: bool) -> void:
	_light = light
	_want.sea = {"sea": 0.75, "long_sand": 1.0, "washing_cove": 0.7, "grass_shoulder": 0.55, "sounding_caves": 0.6, "river_mouth": 0.25, "green_pool": 0.0}.get(place, 0.8)
	_want.river = {"river_mouth": 0.8, "green_pool": 1.0}.get(place, 0.0)
	_want.night = {"night": 1.0, "dusk": 0.45}.get(light, 0.0)
	_want.walking = 0.9 if walking and place == "sea" else 0.0


## High, scattered notes that climb, for something quietly wonderful.
func shimmer(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		var part := t / seconds
		_score.append([_time + t, "note", [12, 16, 19, 21, 24, 28][mini(5, int(part * 4.0) + randi() % 3)], 0.30 * sin(PI * (0.1 + 0.85 * part))])
		t += randf_range(0.35, 1.1)
	_score.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


func _process(dt: float) -> void:
	_time += dt
	for file: String in _kept:
		if _time - _kept[file] > 0.5:
			_want[file] = 0.0
	for file: String in LOOPS:
		var p: AudioStreamPlayer = _loops[file]
		p.volume_linear = move_toward(p.volume_linear, _want[file] * (0.0 if not on else 0.5 if others else 1.0), dt * 0.5)
		if p.volume_linear > 0.0 and not p.playing:
			p.play()
		elif p.volume_linear <= 0.0 and p.playing:
			p.stop()
	if others or not on:
		_score.clear()
		_next_tune = maxf(_next_tune, _time + 6.0)
	if _time > _next_tune:
		_write_tune()
	while not _score.is_empty() and _score[0][0] <= _time:
		var note: Array = _score.pop_front()
		_start(note[1], pow(2.0, note[2] / 12.0), note[3])


## Eight slow bars, then a long rest, so the music stays something you notice now and then.
func _write_tune() -> void:
	var bars: Array = TUNES[_light]
	var at := _time + 0.2
	for bar in 8:
		var notes: Array = bars[bar % 4]
		_score.append([at, "pad", notes[0] + 12, 0.45])
		_score.append([at, "note", notes[0], 0.6])
		var order := [1, 2, 3, 4, 3, 2] if bar % 2 == 0 else [2, 4, 3, 1, 3, 4]
		for i in 6:
			if randf() < (0.55 if _light == "night" else 0.78):
				_score.append([at + (i + 1) * BAR / 8.0 + randf() * 0.03, "note", notes[order[i]], randf_range(0.28, 0.5)])
		if bar % 4 == 3:
			_score.append([at + BAR * 0.5, "note", notes[4] + 5, 0.4])
		at += BAR
	_score.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_next_tune = at + randf_range(28.0, 55.0)


func _start(file: String, pitch: float, loud: float) -> void:
	if not on:
		return
	for p in _spare:
		if not p.playing:
			p.stream = _files[file]
			p.pitch_scale = pitch
			p.volume_linear = loud
			p.play()
			return
