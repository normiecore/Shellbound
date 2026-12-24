class_name BondPlay
extends Node
## What the giant crab does as it gets to know somebody. The rules are in core/bond.gd.

const STAYS := 40.0  ## Seconds up there before it brings them down by itself.

var game: Node
var up := false
var _waits := false
var _asked := -1  ## The visit in which it last held out its claw.
var _run := 0
var _slid := 0.0
var _over: Control
var _lift: Tween  ## The claw going up or down.


func _init(main: Node) -> void:
	game = main


## On opening the game, and on coming back to it.
func begin() -> void:
	_run += 1
	var run := _run
	if Bond.days(game.sim) < Bond.LOOKS:
		return
	await get_tree().create_timer(1.6).timeout
	if run != _run or game.mode != game.Mode.HOME or game.rooms.on() or game.crab_is_moving():
		return
	var crab: CrabModel = game.crab
	crab.drowsy = false
	crab.look_at_point(game.view.global_position, 5.0)
	crab.happy = 2.0
	game.sound.effect("crab", 1.05, 0.7)
	if not game.sim.seen("looked_for"):
		game.sim.mark_seen("looked_for")
		game.nipper.later(game.words.bond.looks)
	elif game.sim.state.home.items.any(func(i: Dictionary) -> bool: return i.id == Bond.SHELL) and not game.sim.seen("doorstep_gift"):
		game.sim.mark_seen("doorstep_gift")
		game.nipper.later(game.words.bond.leaves)


func take(item: Dictionary) -> void:
	var uid := int(item.uid)
	game.walker.go(game.sim.cells(item.id, Sim.tile_of(item), int(item.turn)), true, func() -> void:
		var here: Dictionary = game.sim.by_uid(uid)
		if here.is_empty():
			return
		var what := Bond.take(game.sim, here)
		game.home.refresh()
		game.hud.bump()
		game.sound.play("pick")
		if not what.is_empty():
			var called: String = "a %s seed" % game.content.name_of(what.id).to_lower() if what.kind == "seed" else Satchel.list({what.id: what.n})
			game.hud.say(_fill(game.words.bond.took).format({"thing": called}), 4.5)
		game.save())


func _fill(text: String) -> String:
	var out := text.replace("{crab}", game.crab_name())
	return out.left(1).to_upper() + out.substr(1)


# --- Up on the claw ---------------------------------------------------------------------------------------------------


## After a scratch, once a visit, it holds out its claw.
func scratched() -> void:
	if game.travel.seated and not _waits:  # Petted from the seat, it asks once you are back in the garden.
		_waits = true
		while game.travel.seated:
			await get_tree().process_frame
		await get_tree().create_timer(1.6).timeout
		_waits = false
	if Bond.days(game.sim) < Bond.LIFTS or _asked == int(game.sim.state.visit.number) or game.mode != game.Mode.HOME or game.rooms.on() or not game.ashore.can_go() or game.travel.seated or game.hands.busy():
		return
	_asked = int(game.sim.state.visit.number)
	_run += 1
	var run := _run
	var t := create_tween()
	t.tween_property(game.crab, "offer", 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(1.2).timeout
	if run != _run or game.mode != game.Mode.HOME or game.rooms.on() or game.hud.is_open() or game.hud.cloth.open or game.hands.busy():
		_lower()
		return
	game.hud.open_choice(_fill(game.words.bond.offer), [["Climb on", go_up], ["Not now", func() -> void:
		game.hud.close()
		_lower()]])


func _lower() -> void:
	var run := _run
	while game.mode == game.Mode.MOVING:  # Such as through a door.
		await get_tree().process_frame
	if run != _run:
		return
	if game.ashore.near <= 0.0:
		create_tween().tween_property(game.crab, "offer", 0.0, 0.9).set_trans(Tween.TRANS_SINE)


func go_up() -> void:
	game.hud.close()
	game.hud.hush()
	if not game.ashore.can_go() or game.mode != game.Mode.HOME:
		_lower()
		return
	_run += 1
	var run := _run
	game.set_mode(game.Mode.MOVING)
	game.crab.offer = 1.0
	game.walker.go([game.free_tile_near(Vector2i(0, 5))] as Array[Vector2i], false)
	await get_tree().create_timer(0.3).timeout
	while run == _run and game.walker.is_walking():
		await get_tree().process_frame
	if run != _run:
		return
	await game.ashore._hop(func() -> Vector3: return game.crab.on_claw(Ashore.STAND), 0.4, 0.5)
	if run != _run:
		return
	up = true
	game.ashore.riding = true
	game.sound.effect("step", 0.8, 1.0)
	game.view.recentre()
	game.view.shot = "lift"
	_raise(1.0, 5.0)
	game.sound.play("crab")
	game.sound.shimmer(9.0)
	_over = Control.new()
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.gui_input.connect(_touched)
	game.hud.add_over(_over)
	await get_tree().create_timer(5.5).timeout
	if run != _run:
		return
	if not game.sim.seen("lifted_up"):
		game.sim.mark_seen("lifted_up")
		game.hud.say(_fill(game.words.bond.up), 6.0)
	await get_tree().create_timer(STAYS).timeout
	if run == _run:
		come_down()


func _raise(to: float, seconds: float) -> void:
	if _lift:
		_lift.kill()
	_lift = create_tween()
	_lift.tween_property(game.crab, "lift", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _touched(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_slid += event.relative.length()
		game.view.spin(event.relative)
	elif event is InputEventScreenTouch and event.pressed:
		_slid = 0.0
	elif event is InputEventScreenTouch and _slid < 14.0 and game.crab.lift > 0.9:
		come_down()


func come_down() -> void:
	if not up:
		return
	_run += 1
	var run := _run
	if _over:
		_over.queue_free()
		_over = null
	game.hud.hush()
	_raise(0.0, 3.0)
	await get_tree().create_timer(1.6).timeout
	if run != _run:
		return
	game.view.recentre()
	game.view.shot = "home"
	await get_tree().create_timer(1.5).timeout
	if run != _run:
		return
	up = false
	game.ashore.riding = false
	var tile: Vector2i = game.free_tile_near(Vector2i(0, 5))
	await game.ashore._hop(func() -> Vector3: return game.home.to_global(game.home.tile_middle(tile)), 0.36, 0.5)
	if run != _run:
		return
	game.sound.play("step")
	game.walker.enter(tile, game.home.tile_middle, game.open_at_home)
	game.set_mode(game.Mode.HOME)
	_lower()
	game.save()


## Hours have gone by with the phone away. The rest is put right by Ashore.leave_now.
func cancel() -> void:
	_run += 1
	if _lift:
		_lift.kill()
	game.crab.lift = 0.0
	up = false
	if _over:
		_over.queue_free()
		_over = null
