class_name RunRoomRoute
extends RefCounted

var rooms: Array = []
var current_room_id: String = ""

func reset() -> void:
	rooms.clear()
	current_room_id = ""

func setup_pre_run() -> void:
	reset()
	rooms.append(_build_room("next_round_1", "next_round", "available"))

func setup_cycle(round_number: int, has_event: bool, has_curse: bool = false) -> void:
	reset()
	rooms.append(_build_room("round_%d" % round_number, "round", "available"))
	if has_curse:
		rooms.append(_build_room("curse_%d" % round_number, "curse", "locked"))
	if has_event:
		rooms.append(_build_room("event_%d" % round_number, "event", "locked"))
	rooms.append(_build_room("shop_%d" % round_number, "shop", "locked"))
	rooms.append(_build_room("next_round_%d" % (round_number + 1), "next_round", "locked"))

func load_from_save(data: Dictionary) -> void:
	reset()
	current_room_id = str(data.get("current_room_id", ""))
	for room_data in data.get("rooms", []):
		if room_data is Dictionary:
			rooms.append(room_data.duplicate(true))
	_sanitize_state()

func get_save_data() -> Dictionary:
	return {
		"rooms": get_rooms(),
		"current_room_id": current_room_id
	}

func get_rooms() -> Array:
	var snapshot: Array = []
	for room_data in rooms:
		if room_data is Dictionary:
			snapshot.append(room_data.duplicate(true))
	return snapshot

func get_current_room_kind() -> String:
	if current_room_id == "":
		return "hub"
	return str(get_room(current_room_id).get("kind", "hub"))

func get_room(room_id: String) -> Dictionary:
	var room_index: int = _find_room_index(room_id)
	if room_index < 0:
		return {}
	return rooms[room_index].duplicate(true)

func has_available_room_kind(kind: String) -> bool:
	for room_data in rooms:
		if not (room_data is Dictionary):
			continue
		if str(room_data.get("kind", "")) == kind and str(room_data.get("state", "")) == "available":
			return true
	return false

func enter_room(room_id: String) -> Dictionary:
	var room_index: int = _find_room_index(room_id)
	if room_index < 0:
		return {}
	if str(rooms[room_index].get("state", "")) != "available":
		return {}
	current_room_id = room_id
	rooms[room_index]["state"] = "current"
	return rooms[room_index].duplicate(true)

func enter_available_room_kind(kind: String) -> Dictionary:
	for room_data in rooms:
		if not (room_data is Dictionary):
			continue
		if str(room_data.get("kind", "")) != kind:
			continue
		if str(room_data.get("state", "")) != "available":
			continue
		return enter_room(str(room_data.get("id", "")))
	return {}

func complete_current_room() -> Dictionary:
	if current_room_id == "":
		return {}
	var room_index: int = _find_room_index(current_room_id)
	if room_index < 0:
		current_room_id = ""
		return {}
	rooms[room_index]["state"] = "completed"
	var completed_room: Dictionary = rooms[room_index].duplicate(true)
	current_room_id = ""
	_unlock_next_room(room_index)
	return completed_room

func skip_available_room_kind(kind: String) -> Dictionary:
	for index in range(rooms.size()):
		var room_data: Dictionary = rooms[index]
		if str(room_data.get("kind", "")) != kind:
			continue
		if str(room_data.get("state", "")) != "available":
			continue
		rooms[index]["state"] = "completed"
		var skipped_room: Dictionary = rooms[index].duplicate(true)
		_unlock_next_room(index)
		return skipped_room
	return {}

func _unlock_next_room(room_index: int) -> void:
	var next_index: int = room_index + 1
	if next_index < 0 or next_index >= rooms.size():
		return
	if str(rooms[next_index].get("state", "")) == "locked":
		rooms[next_index]["state"] = "available"

func _build_room(room_id: String, kind: String, state: String) -> Dictionary:
	return {
		"id": room_id,
		"kind": kind,
		"state": state
	}

func _find_room_index(room_id: String) -> int:
	for index in range(rooms.size()):
		var room_data: Dictionary = rooms[index]
		if str(room_data.get("id", "")) == room_id:
			return index
	return -1

func _sanitize_state() -> void:
	if current_room_id == "":
		return
	var room_index: int = _find_room_index(current_room_id)
	if room_index < 0:
		current_room_id = ""
		return
	rooms[room_index]["state"] = "current"
