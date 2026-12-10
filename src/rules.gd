extends RefCounted

static func matches(state: Dictionary, condition: Dictionary) -> bool:
	for key in condition:
		var expected: Variant = condition[key]
		var actual: Variant = value(state, key)
		if expected is Dictionary:
			if expected.has("min") and (not actual is float and not actual is int or actual < expected.min):
				return false
			if expected.has("max") and (not actual is float and not actual is int or actual > expected.max):
				return false
		elif expected is Array:
			if not expected.has(actual):
				return false
		elif actual != expected:
			return false
	return true

static func value(state: Dictionary, path: String) -> Variant:
	var current: Variant = state
	for key in path.split("."):
		if not current is Dictionary:
			return null
		current = current.get(key)
	return current

static func assign(state: Dictionary, path: String, result: Variant) -> void:
	var keys := path.split(".")
	var parent := state
	for index in range(keys.size() - 1):
		parent = parent[keys[index]]
	parent[keys[-1]] = result
