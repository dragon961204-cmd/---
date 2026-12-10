extends RefCounted

const Rules = preload("res://src/rules.gd")

static func start(_definition: Dictionary, id: String) -> Dictionary:
	return {"id": id, "step": 0, "round": 1, "observed": false, "anchor": false, "slow": false, "protected": false}

static func commands(game: RefCounted) -> Array:
	var encounter: Dictionary = game.state.encounter
	var definition: Dictionary = game.book.encounters[encounter.id]
	var available: Array = []
	for row: Dictionary in definition.commands:
		if int(encounter.step) < int(row.get("step", 0)) or not Rules.matches(game.state, row.get("if", {})):
			continue
		if row.mode == "rescue" and not (encounter.anchor or encounter.slow or game.state.knowledge.get("boundary", false)):
			continue
		if game.book.skills.has(row.id):
			if not game.has_skill(row.id):
				continue
			row = row.merged(game.book.skills[row.id])
		available.append(row)
	available.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return game.state.skills.find(a.id) < game.state.skills.find(b.id)
	)
	return available

static func play(game: RefCounted, id: String) -> bool:
	var state: Dictionary = game.state
	var encounter: Dictionary = state.encounter
	var definition: Dictionary = game.book.encounters[encounter.id]
	var selected: Dictionary = {}
	for row: Dictionary in commands(game):
		if row.id == id:
			selected = row
			break
	if selected.is_empty() or state.stamina < selected.get("energy", 0):
		return false
	state.stamina -= selected.get("energy", 0)
	var intent: Dictionary = definition.steps[int(encounter.step)]
	var damage := int(intent.damage)
	var guard := int(selected.get("guard", 0))
	var success: bool = not selected.has("check") or game.roll(selected.check)
	var finished := false
	if success:
		game.say(selected.text)
		match selected.mode:
			"observe":
				encounter.observed = true
			"anchor":
				encounter.anchor = true
			"slow":
				encounter.slow = true
			"delay":
				encounter.protected = true
			"rescue":
				state.zhou = "saved"
				state.relations.zhoulan.marks["為周蘭冒險"] = true
				state.place = definition.shore
				state.flags.route = true
				finished = true
			"leave":
				state.place = definition.exit
				finished = true
	else:
		game.say("船身猛地一沉，你沒能抓牢。")
		damage += 7
		guard = 0
	if game.book.skills.has(id):
		state.mastery[id] = state.mastery.get(id, 0) + 1
		if int(encounter.step) >= 2:
			state.pollution.boundary = "閉眼後仍看得到一條岸線"
			state.traits["界限執著"] = true
	if not finished:
		if encounter.protected and int(encounter.step) == definition.steps.size() - 1:
			guard += 6
		damage = maxi(0, damage - guard)
		state.health = maxf(0, state.health - damage)
		if damage > 0:
			state.sanity = maxf(0, state.sanity - 5)
			game.say("冷水打過船緣。健康減少 %d。" % damage)
		if not encounter.observed and int(encounter.step) >= 2:
			state.pollution.water = "四下無水，耳邊仍有拍岸聲"
		if int(encounter.round) >= 7 and state.health > 0:
			game.say(definition.loss)
			state.place = definition.exit
			finished = true
		encounter.step = mini(int(encounter.step) + 1, definition.steps.size() - 1)
		encounter.round += 1
		encounter.protected = false
	if finished:
		state.encounter = {}
	game.advance(1)
	return true
