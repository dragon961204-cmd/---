extends SceneTree

const Session = preload("res://src/session.gd")
const Saves = preload("res://src/saves.gd")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func check(result: bool, label: String) -> void:
	if not result:
		failures.append(label)
		push_error(label)

func new_run() -> RefCounted:
	var run := Session.new()
	run.start(25)
	check(run.choose("begin_day"), "Opening choice")
	return run

func run() -> void:
	var idle := new_run()
	check(not idle.move_to("old_dike"), "Hidden location stays locked")
	check(idle.move_to("office"), "Ordinary route")
	check(idle.choose("work"), "Complete a shift")
	check(idle.state.tick == 23 and idle.state.money == 98 and idle.state.stamina == 82, "Work and travel costs")
	idle.advance(206 - int(idle.state.tick))
	check(idle.state.zhou == "missing" and idle.state.flags.closed, "Independent NPC schedule and fifth-day recap")

	var rescue := new_run()
	rescue.advance(50)
	check(rescue.move_to("dock") and rescue.choose("crew"), "Recover route from optional investigation")
	check(rescue.move_to("old_dike") and not rescue.move_to("home"), "Old dike route and connection")
	rescue.advance(88 - int(rescue.state.tick))
	check(rescue.state.zhou == "trapped" and rescue.choose("shore_signal"), "Mortal shore rescue")
	check(rescue.state.zhou == "saved" and rescue.state.skills.is_empty(), "Mortal outcome")
	rescue.advance(206 - int(rescue.state.tick))
	check(rescue.state.zhou == "saved" and rescue.state.flags.closed, "Mortal fifth day")

	var ordinary := new_run()
	ordinary.advance(50)
	check(ordinary.move_to("tea") and ordinary.choose("witness"), "Witness interview")
	ordinary.advance(80 - int(ordinary.state.tick))
	check(ordinary.move_to("dock") and ordinary.choose("stop"), "Proof unlocks deterministic persuasion")
	ordinary.advance(206 - int(ordinary.state.tick))
	check(ordinary.state.zhou == "stopped", "Persuasion branch")

	var reported := new_run()
	reported.advance(50)
	check(reported.move_to("dock") and reported.choose("crew"), "Crew testimony")
	check(reported.move_to("yamen") and reported.choose("report"), "Report with route")
	reported.advance(116 - int(reported.state.tick))
	check(reported.state.zhou == "saved", "NPCs execute informed rescue")

	var gifted := new_run()
	gifted.advance(20)
	check(gifted.move_to("office") and gifted.choose("ticket"), "Missed ticket remains discoverable")
	check(gifted.move_to("yamen") and gifted.choose("archive_seal"), "Evidence bypasses trust gate")
	check(gifted.move_to("shrine") and gifted.choose("tan") and gifted.choose("offer_seal"), "Audience via truthful evidence")
	check(gifted.choose("refuse") and not gifted.has_skill("JIE_01"), "Refusal preserves mortal route")
	check(gifted.choose("offer_seal") and gifted.choose("accept") and gifted.has_skill("JIE_01"), "Consensual source-linked gift")
	check(gifted.move_to("dock") and gifted.move_to("old_dike"), "Archive unlocks shore")
	check(gifted.choose("boundary") and gifted.state.pollution.has("boundary"), "Exploration skill and specific symptom")
	check(gifted.choose("stele") and gifted.move_to("dock") and gifted.move_to("shrine"), "Recover inscription")
	check(gifted.choose("second") and gifted.has_skill("JIE_02"), "Second gift")
	check(gifted.reorder("JIE_02", -1) and gifted.state.skills[0] == "JIE_02", "Free skill order")
	gifted.advance(206 - int(gifted.state.tick))
	check(gifted.state.flags.closed and gifted.has_skill("JIE_02"), "Gifted fifth day")
	check(gifted.choose("revoke") and not gifted.has_skill("JIE_01") and not gifted.has_skill("JIE_02"), "Source revocation")

	var boat := new_run()
	boat.advance(74)
	check(boat.move_to("dock") and boat.choose("board"), "Board during crisis")
	var folder := "user://test-prototype"
	DirAccess.make_dir_recursive_absolute(folder)
	check(Saves.save(1, boat.state, folder) == OK, "Save mid-encounter")
	var restored := Session.new()
	check(restored.restore(Saves.load_slot(1, folder)) and restored.state == boat.state, "Restore exact encounter snapshot")
	check(boat.play_turn("leave") and restored.play_turn("leave") and boat.state == restored.state, "RNG state reproduced")
	check(Saves.save(1, restored.state, folder) == OK, "Overwrite slot")
	var survivor := new_run()
	survivor.advance(50)
	check(survivor.move_to("dock") and survivor.choose("crew"), "Learn ferry bell signal")
	check(survivor.move_to("market") and survivor.choose("buy_rope") and survivor.move_to("dock"), "Acquire a rope for the ferry")
	survivor.advance(88 - int(survivor.state.tick))
	check(survivor.choose("board") and survivor.play_turn("watch"), "Observe first ferry intent")
	check(survivor.play_turn("bell") and survivor.play_turn("rope"), "Signal and secure the ferry")
	check(survivor.play_turn("rescue") and survivor.state.zhou == "saved" and survivor.state.health > 0, "Ferry rescue without killing")
	var dialogue := Session.new()
	dialogue.start(27)
	check(Saves.save(3, dialogue.state, folder) == OK and restored.restore(Saves.load_slot(3, folder)), "Save and load dialogue")
	check(restored.state.scene == "opening" and restored.choose("begin_day"), "Continue restored dialogue")
	var drown := new_run()
	drown.advance(74)
	check(drown.move_to("dock") and drown.choose("board"), "Board for lethal route")
	for count in range(7):
		if drown.state.encounter.is_empty():
			break
		drown.play_turn("watch")
	check(drown.state.ending == "drowned", "Drowning ending")
	check(Saves.save(2, drown.state, folder) == OK and restored.restore(Saves.load_slot(2, folder)) and restored.state.ending == "drowned", "Death save and load")
	gifted.state.sanity = 0
	gifted.check_ending()
	check(gifted.state.ending == "collapse", "Mortal collapse")
	var lost := new_run()
	lost.grant("JIE_01")
	lost.state.sanity = 0
	lost.check_ending()
	check(lost.state.ending == "changed", "Gifted loss of reason")
	var ui: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(ui)
	for destination in ["records", "settings", "menu"]:
		ui.go(destination)
	ui.game.start(25)
	for destination in ["play", "map", "people", "journal", "items", "skills", "records"]:
		ui.go(destination)
	ui.game = restored
	ui.game.state = survivor.state
	ui.go("play")
	ui.game = drown
	ui.go("play")
	print("Prototype checks completed. Failures: ", failures.size())
	quit(0 if failures.is_empty() else 1)
