class_name SaveManager
extends RefCounted
## Saves now live in the on-device GameDB database (user://idolstar_db.json).
## Old text saves from earlier versions (user://slot_N.sav, user://autosave.sav)
## are imported once on first open, so existing players keep their progress.
## Slot 0 is the autosave. Slots 1..3 are manual; a Store reward pack adds slot 4.

const SLOT_COUNT := 3
const AUTO_SLOT := 0
const AUTO_PATH := "user://autosave.sav"


static func slot_count() -> int:
	return SLOT_COUNT + DLC.extra_slots()


static func slot_path(slot: int) -> String:
	return "user://slot_%d.sav" % slot


static func _open() -> Dictionary:
	var db := GameDB.load_db()
	if not bool(db.meta.get("legacy_imported", false)):
		_import_legacy(db)
		db.meta["legacy_imported"] = true
		db.meta["legacy_imported_at"] = Time.get_datetime_string_from_system()
		GameDB.save_db(db)
	return db


static func _import_legacy(db: Dictionary) -> int:
	# Old installs kept one payload per file. Copy each into the database
	# without overwriting anything already saved there.
	var imported := 0
	var sources := [[AUTO_SLOT, AUTO_PATH]]
	for i in range(1, SLOT_COUNT + 1):
		sources.append([i, slot_path(i)])
	for pair in sources:
		var slot := int(pair[0])
		var path := String(pair[1])
		if GameDB.slot_exists(db, slot) or not FileAccess.file_exists(path):
			continue
		var payload := _read_legacy_payload(path)
		if payload.is_empty():
			continue
		var st: Variant = payload.get("state", null)
		if not (st is Dictionary):
			continue
		var gs := GameState.from_dict(st)
		gs.slot = slot
		GameDB.put_slot(db, slot, gs, String(payload.get("saved_at", "")))
		imported += 1
	return imported


static func _read_legacy_payload(path: String) -> Dictionary:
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
	if slot < 0 or slot > SLOT_COUNT:
		slot = 1
	state.slot = slot
	var db := _open()
	GameDB.put_slot(db, slot, state)
	GameDB.put_slot(db, AUTO_SLOT, state)
	return GameDB.save_db(db)


static func autosave(state: GameState) -> bool:
	var db := _open()
	GameDB.put_slot(db, AUTO_SLOT, state)
	return GameDB.save_db(db)


static func load_slot(slot: int) -> GameState:
	var db := _open()
	var payload := GameDB.get_slot(db, slot)
	if payload.is_empty():
		return null
	var st: Variant = payload.get("state", null)
	if st is Dictionary:
		var gs := GameState.from_dict(st)
		gs.slot = slot
		return gs
	return null


static func load_autosave() -> GameState:
	return load_slot(AUTO_SLOT)


static func delete_slot(slot: int) -> bool:
	var db := _open()
	GameDB.delete_slot(db, slot)
	return GameDB.save_db(db)


static func slot_info(slot: int) -> Dictionary:
	return GameDB.slot_info(_open(), slot)


static func any_save_exists() -> bool:
	var db := _open()
	for i in range(0, slot_count() + 1):
		if GameDB.slot_exists(db, i):
			return true
	return false


static func latest_state() -> GameState:
	var auto := load_autosave()
	if auto != null:
		return auto
	var db := _open()
	var best_slot := 0
	var best_time := ""
	for i in range(1, SLOT_COUNT + 1):
		if not GameDB.slot_exists(db, i):
			continue
		var info := GameDB.slot_info(db, i)
		var stamp := String(info.get("saved_at", ""))
		if stamp >= best_time:
			best_time = stamp
			best_slot = i
	if best_slot > 0:
		return load_slot(best_slot)
	return null
