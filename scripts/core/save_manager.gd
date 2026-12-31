class_name SaveManager
extends RefCounted
## Text saves in user:// (the phone's private app storage). Three manual slots
## plus an autosave. var_to_str keeps integer types intact across load.

const SLOT_COUNT := 3
const AUTO_PATH := "user://autosave.sav"


static func slot_path(slot: int) -> String:
	return "user://slot_%d.sav" % slot


static func _write(path: String, state: GameState) -> bool:
	var payload := {"saved_at": Time.get_datetime_string_from_system(), "state": state.to_dict()}
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(var_to_str(payload))
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_dst := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_dst)
	var err := DirAccess.rename_absolute(abs_tmp, abs_dst)
	return err == OK


static func _read_payload(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	if txt.strip_edges() == "":
		return {}
	var parsed: Variant = str_to_var(txt)
	if parsed is Dictionary and parsed.has("state"):
		return parsed
	return {}


static func save_slot(state: GameState, slot: int = -1) -> bool:
	if slot < 0:
		slot = state.slot
	state.slot = slot
	var ok := _write(slot_path(slot), state)
	if ok:
		_write(AUTO_PATH, state)
	return ok


static func autosave(state: GameState) -> bool:
	return _write(AUTO_PATH, state)


static func load_slot(slot: int) -> GameState:
	var payload := _read_payload(slot_path(slot))
	if payload.is_empty():
		return null
	var st: Variant = payload.get("state", null)
	if st is Dictionary:
		var gs := GameState.from_dict(st)
		gs.slot = slot
		return gs
	return null


static func load_autosave() -> GameState:
	var payload := _read_payload(AUTO_PATH)
	if payload.is_empty():
		return null
	var st: Variant = payload.get("state", null)
	if st is Dictionary:
		return GameState.from_dict(st)
	return null


static func delete_slot(slot: int) -> bool:
	var path := slot_path(slot)
	if FileAccess.file_exists(path):
		return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
	return true


static func slot_info(slot: int) -> Dictionary:
	var payload := _read_payload(slot_path(slot))
	if payload.is_empty():
		return {"exists": false, "slot": slot}
	var st: Dictionary = payload.get("state", {})
	var player: Dictionary = st.get("player", {})
	var season: Dictionary = st.get("season", {})
	return {
		"exists": true, "slot": slot, "saved_at": String(payload.get("saved_at", "")),
		"name": String(player.get("name", "Unknown")), "season": int(season.get("number", 1)),
		"day": int(st.get("day", 1)), "fans": int(player.get("fans", 0)), "money": int(player.get("money", 0)),
		"status": String(player.get("status", "contesting")), "outcome": String(season.get("outcome", "")),
	}


static func any_save_exists() -> bool:
	if FileAccess.file_exists(AUTO_PATH):
		return true
	for i in range(1, SLOT_COUNT + 1):
		if FileAccess.file_exists(slot_path(i)):
			return true
	return false


static func latest_state() -> GameState:
	var auto := load_autosave()
	if auto != null:
		return auto
	var best_slot := 0
	var best_time := 0
	for i in range(1, SLOT_COUNT + 1):
		var path := slot_path(i)
		if FileAccess.file_exists(path):
			var t := FileAccess.get_modified_time(path)
			if t > best_time:
				best_time = t
				best_slot = i
	if best_slot > 0:
		return load_slot(best_slot)
	return null
