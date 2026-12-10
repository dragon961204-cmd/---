extends RefCounted

const Rules = preload("res://src/rules.gd")
const Encounter = preload("res://src/encounter.gd")
const BOOK = preload("res://data/prologue.tres")

var book: Dictionary
var state: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _init() -> void:
	book = JSON.parse_string(BOOK.text)

func start(seed_value: int = -1) -> void:
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	state = book.initial.duplicate(true)
	for key in book.npcs:
		state.relations[key] = book.npcs[key].relation.duplicate(true)
	state.rng = str(rng.state)

func say(message: String) -> void:
	if message.is_empty():
		return
	state.log.push_front(message)
	if state.log.size() > 80:
		state.log.pop_back()

func eligible(row: Dictionary) -> bool:
	return Rules.matches(state, row.get("if", {})) and (
		not row.get("once", false) or not state.done.has(row.id)
	)

func can_act(row: Dictionary) -> bool:
	return eligible(row) and state.stamina >= row.get("energy", 0) and state.money >= row.get("price", 0)

func move_to(id: String) -> bool:
	if state.ending != "" or state.scene != "" or not state.encounter.is_empty():
		return false
	if not book.locations.has(id) or id == state.place:
		return false
	var destination: Dictionary = book.locations[id]
	if not eligible(destination):
		return false
	var origin: Dictionary = book.locations[state.place]
	if destination.has("via") and destination.via != state.place:
		return false
	if origin.has("via") and origin.via != id:
		return false
	state.place = id
	advance(int(destination.get("travel", origin.get("travel", 1))))
	return true

func actions() -> Array:
	if state.scene != "":
		return book.scenes[state.scene].choices.filter(eligible)
	return book.actions.filter(func(row: Dictionary) -> bool:
		return row.at == state.place and eligible(row)
	)

func choose(id: String) -> bool:
	if state.ending != "" or not state.encounter.is_empty():
		return false
	for row: Dictionary in actions():
		if row.id != id or not can_act(row):
			continue
		state.scene = ""
		state.stamina -= row.get("energy", 0)
		state.money -= row.get("price", 0)
		var effects: Dictionary = row
		if row.has("check") and not roll(row.check):
			effects = row.fail
		apply(effects)
		if row.get("once", false):
			state.done[id] = true
		if row.has("practice"):
			practice(row.practice, id)
		advance(int(row.get("time", 0)))
		return true
	return false

func practice(attribute: String, activity: String) -> void:
	var day := floori(state.tick / 48.0)
	var record := "%s:%s" % [day, activity]
	if state.practice.has(record):
		return
	state.practice[record] = true
	state.progress[attribute] = state.progress.get(attribute, 0) + 1
	if state.progress[attribute] >= 3 and state.growth.get(attribute, -1) != day:
		state.progress[attribute] -= 3
		state.growth[attribute] = day
		state.attributes[attribute] = mini(100, int(state.attributes[attribute]) + 1)

func roll(check: Dictionary) -> bool:
	var chance := float(Rules.value(state, check.stat)) + float(check.get("modifier", 0))
	var result := rng.randi_range(1, 100) <= clampf(chance, 5, 95)
	state.rng = str(rng.state)
	return result

func apply(row: Dictionary) -> void:
	for path in row.get("set", {}):
		Rules.assign(state, path, row.set[path])
	for path in row.get("add", {}):
		var amount: Variant = Rules.value(state, path)
		var result: float = (0 if amount == null else amount) + row.add[path]
		if path in ["health", "stamina", "sanity"] or path.begins_with("relations."):
			result = clampf(result, 0, 100)
		Rules.assign(state, path, result)
	if row.has("grant"):
		grant(row.grant)
	if row.has("revoke"):
		state.patrons[row.revoke] = false
	if row.has("begin"):
		state.encounter = Encounter.start(book.encounters[row.begin], row.begin)
	say(row.get("text", ""))

func advance(ticks: int) -> void:
	var target: int = state.tick + ticks
	for event: Dictionary in book.events:
		if event.tick > target:
			break
		if state.done.has(event.id):
			continue
		state.tick = maxi(int(state.tick), int(event.tick))
		state.done[event.id] = true
		for branch: Dictionary in event.branches:
			if eligible(branch):
				apply(branch)
				break
	state.tick = target
	check_ending()

func check_ending() -> void:
	if state.health <= 0:
		state.ending = "drowned"
	elif state.sanity <= 0:
		state.ending = "changed" if true in state.patrons.values() else "collapse"
	if state.ending != "":
		state.encounter = {}
		state.scene = ""

func grant(id: String) -> void:
	var source: String = book.skills[id].source
	for active in state.patrons:
		if state.patrons[active] and active != source:
			if not book.gods[source].consents.has(active) or not book.gods[active].consents.has(source):
				return
	state.patrons[source] = true
	if not state.skills.has(id):
		state.skills.append(id)

func has_skill(id: String) -> bool:
	return state.skills.has(id) and state.patrons.get(book.skills[id].source, false)

func reorder(id: String, delta: int) -> bool:
	if not state.encounter.is_empty() or not has_skill(id):
		return false
	var index: int = state.skills.find(id)
	var next := clampi(index + delta, 0, state.skills.size() - 1)
	state.skills.remove_at(index)
	state.skills.insert(next, id)
	return true

func play_turn(id: String) -> bool:
	if state.encounter.is_empty() or state.ending != "":
		return false
	return Encounter.play(self, id)

func restore(snapshot: Dictionary) -> bool:
	if snapshot.get("version") != book.initial.version or not str(snapshot.get("rng", "")).is_valid_int():
		return false
	for key in book.initial:
		if not snapshot.has(key):
			return false
		var expected := typeof(book.initial[key])
		var actual := typeof(snapshot[key])
		if expected != actual and not (expected in [TYPE_FLOAT, TYPE_INT] and actual in [TYPE_FLOAT, TYPE_INT]):
			return false
	if not book.locations.has(snapshot.place) or (snapshot.scene != "" and not book.scenes.has(snapshot.scene)):
		return false
	if not snapshot.encounter.is_empty() and not book.encounters.has(snapshot.encounter.get("id")):
		return false
	state = snapshot
	rng.state = int(state.rng)
	return true
