class_name GameDB
extends RefCounted
## On-device database. A single versioned JSON document in user:// holds save
## slots, entitlements, community data and metadata. Each slot keeps its state
## as a var_to_str text so integer types survive exactly. Schema migrations run
## in order every time the database is opened, so old installs upgrade safely.

const DB_PATH := "user://idolstar_db.json"
const SCHEMA_VERSION := 4


static func empty() -> Dictionary:
	return {
		"schema_version": 0,
		"meta": {"created": "", "app": "Idol Star"},
		"slots": {},
		"entitlements": {},
		"community": {},
		"agents": {},
	}


static func load_db(path: String = DB_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		var fresh := empty()
		fresh["meta"]["created"] = Time.get_datetime_string_from_system()
		return migrate(fresh)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return migrate(empty())
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return migrate(empty())
	var db: Dictionary = parsed
	if not (db.get("slots", {}) is Dictionary):
		db["slots"] = {}
	return migrate(db)


static func save_db(db: Dictionary, path: String = DB_PATH) -> bool:
	db["schema_version"] = SCHEMA_VERSION
	db["meta"]["updated"] = Time.get_datetime_string_from_system()
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(db, "\t"))
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_dst := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(abs_dst)
	return DirAccess.rename_absolute(abs_tmp, abs_dst) == OK


# ------------------------------------------------------------------ migrations

static func migrate(db: Dictionary) -> Dictionary:
	var v := int(db.get("schema_version", 0))
	if v < 1:
		_migrate_1_slots(db)
	if v < 2:
		_migrate_2_entitlements(db)
	if v < 3:
		_migrate_3_community(db)
	if v < 4:
		_migrate_4_agents(db)
	db["schema_version"] = SCHEMA_VERSION
	return db


static func _migrate_1_slots(db: Dictionary) -> void:
	# v0 -> v1: a flat list of saved games ("state" at the top level, the old
	# single-save format) becomes a slots table keyed by slot number.
	if not (db.get("slots", null) is Dictionary):
		db["slots"] = {}
	if db.has("state") and db.size() > 0:
		var legacy_text := var_to_str(db.get("state"))
		db["slots"]["0"] = {"saved_at": String(db.get("saved_at", "")), "state_text": legacy_text}
		db.erase("state")
	if not (db.get("meta", null) is Dictionary):
		db["meta"] = {"created": Time.get_datetime_string_from_system(), "app": "Idol Star"}


static func _migrate_2_entitlements(db: Dictionary) -> void:
	# v1 -> v2: DLC entitlements. Older test builds stored a plain owned list.
	var ent: Variant = db.get("entitlements", null)
	if not (ent is Dictionary):
		ent = {}
	var ent_d: Dictionary = ent
	if not (ent_d.get("owned", null) is Dictionary):
		ent_d["owned"] = {}
	var legacy_owned: Variant = ent_d.get("owned_list", null)
	if legacy_owned is Array:
		for pack_id in legacy_owned:
			if not ent_d["owned"].has(String(pack_id)):
				ent_d["owned"][String(pack_id)] = {"source": "legacy", "test": true, "day": 0}
		ent_d.erase("owned_list")
	if not ent_d.has("test_mode"):
		ent_d["test_mode"] = true
	db["entitlements"] = ent_d


static func _migrate_3_community(db: Dictionary) -> void:
	# v2 -> v3: local community feed, leaderboard cache and sync queue.
	var c: Variant = db.get("community", null)
	if not (c is Dictionary):
		c = {}
	var cd: Dictionary = c
	if not (cd.get("posts", null) is Array):
		cd["posts"] = []
	if not (cd.get("scores", null) is Array):
		cd["scores"] = []
	if not (cd.get("queue", null) is Array):
		cd["queue"] = []
	if not cd.has("last_sync"):
		cd["last_sync"] = ""
	db["community"] = cd
	for key in db["slots"].keys():
		var slot: Variant = db["slots"][key]
		if slot is Dictionary and slot.has("state_text") and not slot.has("summary"):
			slot["summary"] = _summary_from_text(String(slot["state_text"]))


static func _migrate_4_agents(db: Dictionary) -> void:
	# v3 -> v4: learned NPC agent weights live in their own table so they
	# survive sessions and seasons. Keyed by agent_key (archetype/role).
	if not (db.get("agents", null) is Dictionary):
		db["agents"] = {}
	for key in db["agents"].keys():
		var entry: Variant = db["agents"][key]
		if not (entry is Dictionary):
			db["agents"][key] = {}
			continue
		if not (entry.get("q", null) is Dictionary):
			entry["q"] = {}
		if not entry.has("epsilon"):
			entry["epsilon"] = 0.3


static func _summary_from_text(text: String) -> Dictionary:
	var parsed: Variant = str_to_var(text)
	if not (parsed is Dictionary):
		return {}
	var player: Dictionary = parsed.get("player", {})
	var season: Dictionary = parsed.get("season", {})
	return {
		"name": String(player.get("name", "Unknown")), "season": int(season.get("number", 1)),
		"day": int(parsed.get("day", 1)), "fans": int(player.get("fans", 0)),
		"money": int(player.get("money", 0)), "status": String(player.get("status", "contesting")),
		"outcome": String(season.get("outcome", "")),
	}


# ------------------------------------------------------------------ slots

static func put_slot(db: Dictionary, slot: int, state: GameState, saved_at: String = "") -> void:
	if saved_at == "":
		saved_at = Time.get_datetime_string_from_system()
	var summary := {
		"name": String(state.player.get("name", "Unknown")), "season": int(state.season.get("number", 1)),
		"day": int(state.day), "fans": int(state.player.get("fans", 0)),
		"money": int(state.player.get("money", 0)), "status": String(state.player.get("status", "contesting")),
		"outcome": String(state.season.get("outcome", "")),
	}
	db["slots"][str(slot)] = {"saved_at": saved_at, "state_text": var_to_str(state.to_dict()), "summary": summary}


static func get_slot(db: Dictionary, slot: int) -> Dictionary:
	var key := str(slot)
	if not db.get("slots", {}).has(key):
		return {}
	var entry: Variant = db["slots"][key]
	if not (entry is Dictionary):
		return {}
	if entry.has("state_text"):
		var parsed: Variant = str_to_var(String(entry["state_text"]))
		if parsed is Dictionary:
			return {"saved_at": String(entry.get("saved_at", "")), "state": parsed}
	if entry.has("state") and entry["state"] is Dictionary:
		# Old row that was never re-encoded: accept it as a fallback.
		return {"saved_at": String(entry.get("saved_at", "")), "state": entry["state"]}
	return {}


static func delete_slot(db: Dictionary, slot: int) -> bool:
	var key := str(slot)
	if db["slots"].has(key):
		db["slots"].erase(key)
		return true
	return false


static func slot_exists(db: Dictionary, slot: int) -> bool:
	return db.get("slots", {}).has(str(slot))


static func slot_info(db: Dictionary, slot: int) -> Dictionary:
	var key := str(slot)
	if not db.get("slots", {}).has(key):
		return {"exists": false, "slot": slot}
	var entry: Dictionary = db["slots"][key]
	var summary: Dictionary = entry.get("summary", {})
	if summary.is_empty():
		var p := get_slot(db, slot)
		if p.is_empty():
			return {"exists": false, "slot": slot}
		var st: Dictionary = p.state
		var player: Dictionary = st.get("player", {})
		var season: Dictionary = st.get("season", {})
		summary = {"name": String(player.get("name", "Unknown")), "season": int(season.get("number", 1)), "day": int(st.get("day", 1)), "fans": int(player.get("fans", 0)), "money": int(player.get("money", 0)), "status": String(player.get("status", "contesting")), "outcome": String(season.get("outcome", ""))}
	var out: Dictionary = summary.duplicate(true)
	out["exists"] = true
	out["slot"] = slot
	out["saved_at"] = String(entry.get("saved_at", ""))
	return out
