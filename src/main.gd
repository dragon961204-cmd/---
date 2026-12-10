extends Control

const Session = preload("res://src/session.gd")
const Saves = preload("res://src/saves.gd")
const Encounter = preload("res://src/encounter.gd")
const Illustration = preload("res://src/illustration.gd")
const INK := Color("#242321")
const PAPER := Color("#e9e3d4")
const RED := Color("#8a302b")

var game := Session.new()
var page := "menu"
var notice := ""
var frame: VBoxContainer
var content: VBoxContainer
var large_text := false

func _ready() -> void:
	render()

func render() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var palette := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "PingFang TC"])
	palette.default_font = font
	palette.default_font_size = 21 if large_text else 18
	palette.set_color("font_color", "Label", INK)
	for property in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		palette.set_color(property, "Button", INK if property == "font_color" else RED)
	palette.set_color("font_disabled_color", "Button", Color("#69645c"))
	for key in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = PAPER if key == "normal" else Color("#ded6c3")
		style.border_color = RED if key in ["hover", "focus", "pressed"] else Color("#998c78")
		style.border_width_bottom = 1
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 5
		style.content_margin_bottom = 5
		palette.set_stylebox(key, "Button", style)
	theme = palette
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 24)
	add_child(margin)
	frame = VBoxContainer.new()
	frame.add_theme_constant_override("separation", 8)
	margin.add_child(frame)
	heading(frame, "邪祟　／　渡亡人", 29)
	if not game.state.is_empty() and page != "menu":
		status()
		add_nav()
	if not notice.is_empty():
		line(frame, notice)
	frame.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	scroll.add_child(content)
	match page:
		"menu": menu()
		"settings": settings()
		"records": records()
		"map": map_page()
		"people": people()
		"journal": journal()
		"items": items()
		"skills": skills()
		_: play()

func heading(parent: Container, words: String, size: int = 22) -> void:
	var title := line(parent, words)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["PMingLiU", "Noto Serif CJK TC", "Songti TC"])
	title.add_theme_font_override("font", serif)
	title.add_theme_font_size_override("font_size", size)
	title.add_theme_color_override("font_color", RED)

func line(parent: Container, words: String) -> Label:
	var label := Label.new()
	label.text = words
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func button(parent: Container, words: String, action: Callable, disabled: bool = false) -> void:
	var control := Button.new()
	control.text = words
	control.disabled = disabled
	control.pressed.connect(action)
	parent.add_child(control)

func go(destination: String) -> void:
	page = destination
	notice = ""
	render()

func status() -> void:
	var state: Dictionary = game.state
	var clock := int(state.tick) % 48
	var sanity := "清醒"
	if state.sanity < 20:
		sanity = "瀕臨失理"
	elif state.sanity < 45:
		sanity = "紊亂"
	elif state.sanity < 70:
		sanity = "動搖"
	line(frame, "第 %d 日　%02d:%02d　｜　%s　｜　健康 %d　體力 %d　銀錢 %d 文　｜　%s" % [
		floori(state.tick / 48.0) + 1, clock >> 1, clock % 2 * 30, game.book.locations[state.place].name,
		state.health, state.stamina, state.money, sanity
	])

func add_nav() -> void:
	var nav := HFlowContainer.new()
	frame.add_child(nav)
	for entry in [["當前場景","play"],["縣境","map"],["人物","people"],["簿冊","journal"],["行囊","items"],["異術","skills"],["存讀檔","records"],["主選單","menu"]]:
		button(nav, entry[0], go.bind(entry[1]))

func menu() -> void:
	heading(content, "青溪縣")
	line(content, "許硯秋在河運行管帳。青溪渡口換了新路，舊票卻還有人拿來核銷。")
	button(content, "新遊戲", func(): game.start(); go("play"))
	if not game.state.is_empty():
		button(content, "繼續遊戲", go.bind("play"))
	button(content, "讀取", go.bind("records"))
	button(content, "設定", go.bind("settings"))
	button(content, "離開", get_tree().quit)

func settings() -> void:
	button(content, "文字大小　%s" % ("大" if large_text else "標準"), func(): large_text = not large_text; render())
	button(content, "返回主選單", go.bind("menu"))

func records() -> void:
	heading(content, "存讀檔")
	for slot in range(1, Saves.COUNT + 1):
		var snapshot := Saves.load_slot(slot)
		var row := HFlowContainer.new()
		content.add_child(row)
		var date := "空白"
		if not snapshot.is_empty() and snapshot.has("tick"):
			date = "第 %d 日" % (floori(snapshot.tick / 48.0) + 1)
		line(row, "卷 %d　%s" % [slot, date])
		button(row, "讀取", load_record.bind(slot), snapshot.is_empty())
		button(row, "存入此卷", save_record.bind(slot), game.state.is_empty())
	if game.state.is_empty():
		button(content, "返回主選單", go.bind("menu"))

func load_record(slot: int) -> void:
	if game.restore(Saves.load_slot(slot)):
		go("play")
	else:
		notice = "此卷無法讀取。"
		render()

func save_record(slot: int) -> void:
	var error := Saves.save(slot, game.state)
	notice = "已存入卷 %d。" % slot if error == OK else "寫入失敗。"
	render()

func map_page() -> void:
	var state: Dictionary = game.state
	heading(content, "青溪縣境")
	line(content, "縣城各處相距半小時。舊堤只能由新渡口沿岸步行。")
	for id in game.book.locations:
		var place: Dictionary = game.book.locations[id]
		if not game.eligible(place):
			continue
		var origin: Dictionary = game.book.locations[state.place]
		var allowed: bool = id != state.place and state.ending == "" and state.scene == "" and state.encounter.is_empty()
		allowed = allowed and place.get("via", state.place) == state.place and origin.get("via", id) == id
		var travel := int(place.get("travel", origin.get("travel", 1))) * 30
		var label: String = "%s　｜　%s" % [place.name, "目前所在地" if id == state.place else duration(travel)]
		button(content, label, travel_to.bind(id), not allowed)

func travel_to(id: String) -> void:
	if game.move_to(id):
		go("play")

func people() -> void:
	heading(content, "人物")
	for id in game.book.npcs:
		var npc: Dictionary = game.book.npcs[id]
		var relation: Dictionary = game.state.relations[id]
		var attitude := "願意與你說話"
		if relation.trust >= 70:
			attitude = "信得過你"
		elif relation.trust < 45:
			attitude = "對你有所保留"
		line(content, "%s　｜　%s　%s" % [npc.name, attitude, "、".join(relation.marks.keys())])

func journal() -> void:
	heading(content, "簿冊")
	for id in game.state.knowledge:
		var entry: Dictionary = game.book.knowledge[id]
		line(content, "【%s】%s　%s" % [entry.type, entry.title, entry.text])
	if game.state.flags.get("closed", false):
		heading(content, "第五日　｜　案件回顧")
		line(content, game.book.outcomes[game.state.zhou])
		line(content, "身分　%s" % ("非凡者" if true in game.state.patrons.values() else "凡人"))
		if game.state.knowledge.has("stele"):
			line(content, "你帶回了殘碑拓記，可再尋其他地志交叉核對。")
		else:
			line(content, "方岑還留著一份舊堤圖的索引。")
	heading(content, "行事記")
	for message in game.state.log:
		line(content, message)

func items() -> void:
	heading(content, "行囊與身況")
	for id in game.state.items:
		if game.state.items[id] > 0:
			line(content, "%s × %d" % [game.book.items[id], game.state.items[id]])
	for key in game.state.attributes:
		line(content, "%s　%d" % [key, game.state.attributes[key]])
	for symptom in game.state.pollution.values():
		line(content, "察覺　" + symptom)
	for trait_name in game.state.traits:
		line(content, "特質　" + trait_name)

func skills() -> void:
	heading(content, "異術")
	if game.state.skills.is_empty():
		line(content, "尚未獲授異術。")
	for id in game.state.skills:
		var skill: Dictionary = game.book.skills[id]
		line(content, "%s　｜　%s　%s" % [skill.name, game.book.gods[skill.source].name, "可用" if game.has_skill(id) else "已收回"])
		line(content, skill.desc)
		var row := HFlowContainer.new()
		content.add_child(row)
		var locked: bool = not game.has_skill(id) or not game.state.encounter.is_empty()
		button(row, "上移", move_skill.bind(id, -1), locked)
		button(row, "下移", move_skill.bind(id, 1), locked)

func move_skill(id: String, delta: int) -> void:
	if game.reorder(id, delta):
		render()

func add_illustration(motif: String) -> void:
	var art := Illustration.new()
	art.motif = motif
	content.add_child(art)

func play() -> void:
	var state: Dictionary = game.state
	if state.ending != "":
		var ending: Array = game.book.endings[state.ending]
		heading(content, ending[0])
		line(content, ending[1])
		if state.traits.has("守諾"):
			line(content, "小滿在桌上留了一包桂花糕。")
		button(content, "翻開存讀檔", go.bind("records"))
		return
	if not state.encounter.is_empty():
		encounter_page()
		return
	if state.scene != "":
		var scene: Dictionary = game.book.scenes[state.scene]
		heading(content, scene.title)
		add_illustration(scene.get("visual", "room"))
		line(content, scene.text)
	else:
		var place: Dictionary = game.book.locations[state.place]
		heading(content, place.name)
		add_illustration(place.get("visual", "room"))
		line(content, place.desc)
		if not state.log.is_empty():
			line(content, state.log[0])
		if state.flags.get("closed", false):
			button(content, "閱讀第五日案件回顧", go.bind("journal"))
	for row: Dictionary in game.actions():
		button(content, cost(row, true), choose.bind(row.id), not game.can_act(row))

func encounter_page() -> void:
	var state: Dictionary = game.state
	var fight: Dictionary = state.encounter
	var definition: Dictionary = game.book.encounters[fight.id]
	var step: Dictionary = definition.steps[int(fight.step)]
	heading(content, "%s　｜　第 %d 回合　%s" % [definition.name, fight.round, step.name])
	add_illustration(definition.get("visual", "river"))
	line(content, step.hint)
	if fight.observed:
		line(content, step.detail)
		if int(fight.step) == 1 and definition.has("subject"):
			line(content, game.book.bestiary[definition.subject].presentation)
	for row: Dictionary in Encounter.commands(game):
		button(content, cost(row, false), turn.bind(row.id), state.stamina < row.get("energy", 0))
	heading(content, "回合紀錄")
	for message in state.log.slice(0, 6):
		line(content, message)

func duration(minutes: int) -> String:
	if minutes < 60:
		return "%d 分鐘" % minutes
	return "%d 小時%s" % [floori(minutes / 60.0), " 30 分鐘" if minutes % 60 else ""]

func cost(row: Dictionary, clock: bool) -> String:
	var label: String = row.name
	if clock and row.get("time", 0) > 0:
		label += "　｜　" + duration(int(row.time) * 30)
	if row.get("energy", 0) > 0:
		label += "　體力 %d" % row.energy
	if row.get("price", 0) > 0:
		label += "　%d 文" % row.price
	return label

func choose(id: String) -> void:
	if game.choose(id):
		render()

func turn(id: String) -> void:
	if game.play_turn(id):
		render()
