extends RefCounted

const FOLDER := "user://"
const COUNT := 3

static func save(slot: int, state: Dictionary, folder: String = FOLDER) -> Error:
	var path := folder.path_join("record_%d.save" % slot)
	var draft := path + ".tmp"
	var file := FileAccess.open(draft, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(state)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		return error
	return DirAccess.rename_absolute(draft, path)

static func load_slot(slot: int, folder: String = FOLDER) -> Dictionary:
	var file := FileAccess.open(folder.path_join("record_%d.save" % slot), FileAccess.READ)
	if file == null:
		return {}
	var result: Variant = file.get_var(false)
	return result if result is Dictionary else {}
