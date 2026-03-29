class_name RunCurseRoomState
extends RefCounted

var active_curse: Dictionary = {}

func reset() -> void:
	active_curse.clear()

func load_from_save(data: Dictionary) -> void:
	reset()
	var saved_curse: Dictionary = data.get("active_curse", {})
	if saved_curse is Dictionary:
		active_curse = saved_curse.duplicate(true)

func get_save_data() -> Dictionary:
	return {
		"active_curse": active_curse.duplicate(true)
	}

func refresh_localized_strings() -> void:
	if active_curse.is_empty():
		return
	active_curse = Localization.localize_record(active_curse)

func is_active() -> bool:
	return not active_curse.is_empty()

func prepare_random_curse(curse_catalog: Array, owned_ids: Array[String], rng: RandomNumberGenerator) -> Dictionary:
	if is_active():
		return active_curse.duplicate(true)
	var available: Array = []
	for curse_definition in curse_catalog:
		if not (curse_definition is Dictionary):
			continue
		var curse_id: String = str(curse_definition.get("id", ""))
		if curse_id == "" or owned_ids.has(curse_id):
			continue
		available.append(curse_definition)
	if available.is_empty():
		return {}
	var total_weight: float = 0.0
	for curse_definition in available:
		total_weight += max(0.0, float(curse_definition.get("weight", 1.0)))
	var selected: Dictionary = {}
	if total_weight <= 0.0:
		selected = available[rng.randi_range(0, available.size() - 1)]
	else:
		var roll: float = rng.randf_range(0.0, total_weight)
		var cursor: float = 0.0
		for curse_definition in available:
			cursor += max(0.0, float(curse_definition.get("weight", 1.0)))
			if roll <= cursor:
				selected = curse_definition
				break
	if selected.is_empty():
		selected = available[available.size() - 1]
	active_curse = Localization.localize_record(selected.duplicate(true))
	return active_curse.duplicate(true)

func take_curse() -> Dictionary:
	if active_curse.is_empty():
		return {}
	var taken: Dictionary = active_curse.duplicate(true)
	active_curse.clear()
	return taken

func get_snapshot() -> Dictionary:
	return {
		"active": is_active(),
		"curse": active_curse.duplicate(true)
	}
