class_name DLC
extends RefCounted
## Content packs, entitlement manager and the local test unlock path.
## Entitlements live in the on-device database (GameDB), not in a save file, so
## buying or removing a pack never touches base-game saves. Every gameplay
## module that reads DLC content must treat a missing pack as "feature off".

const PACKS := [
	{
		"id": "world_tour", "title": "World Tour Pack", "price": "R79",
		"tagline": "Take the show on the road.",
		"desc": "Tour cities across South Africa and the world, international judges, new venues and a full tour management loop with routing, venues, travel and ticket sales.",
		"bullets": ["12 tour cities: Johannesburg, Cape Town, Durban to London, New York, Tokyo and more", "4 international judges with new tastes", "New venues with capacity and prestige", "Tour manager: pick a route, book venues, set ticket prices, travel and recover"],
	},
	{
		"id": "duets_groups", "title": "Duets & Groups Pack", "price": "R59",
		"tagline": "Two voices, one crown.",
		"desc": "Start a Duets & Groups season where you manage a partner or a group, sing pair performances in the live shows, and balance your partner's strengths and ego.",
		"bullets": ["New Duets & Groups season type", "Pick a partner or a trio and keep the group happy", "Pair performances in live shows with harmony scoring", "Group rights and split decisions"],
	},
	{
		"id": "producer_songwriter", "title": "Producer & Songwriter Pack", "price": "R79",
		"tagline": "Write the hit they will sing.",
		"desc": "Write and produce original songs in a studio mini-workflow, then track royalties and chart positions as your catalogue earns season after season.",
		"bullets": ["Write a song: title, genre, mood, structure, hook", "Produce it step by step: demo, arrangement, mix, master", "Release it, earn royalties and track weekly chart positions", "Your song pack works in the season songbook too"],
	},
	{
		"id": "judges_feuds", "title": "Judges & Feuds Pack", "price": "R49",
		"tagline": "The drama has its own judge's chair.",
		"desc": "New judges with deep personalities, more drama arcs and an all-star judges' rivalry that runs all season and pulls you into the middle of it.",
		"bullets": ["4 new judge personalities with long memories and strong opinions", "Judge rivalry table with weekly points and blow-ups", "Extra drama arcs for contestants, feuds and alliances", "Judge favours and grudges that change scores"],
	},
	{
		"id": "rewards", "title": "Rewards Pack", "price": "R39",
		"tagline": "Look like the star you are.",
		"desc": "Exclusive stage outfits, stage looks, an extra song pack and one more save slot. Bonus items are cosmetic or small bonuses and never break saves.",
		"bullets": ["6 exclusive outfits with style ratings", "Stage look presets for your profile card", "Song pack: 6 extra original songs in the songbook", "One extra save slot (slot 4)"],
	},
]

const TEST_CODES := {
	"IDOL-WORLDTOUR-TEST": "world_tour",
	"IDOL-DUETS-TEST": "duets_groups",
	"IDOL-PRODUCER-TEST": "producer_songwriter",
	"IDOL-JUDGES-TEST": "judges_feuds",
	"IDOL-REWARDS-TEST": "rewards",
	"IDOL-ALLACCESS-TEST": "*",
}

const RECEIPT_DIR := "user://receipts"


static func pack(pack_id: String) -> Dictionary:
	for p in PACKS:
		if String(p.id) == pack_id:
			return p
	return {}


static func pack_ids() -> Array:
	var out: Array = []
	for p in PACKS:
		out.append(String(p.id))
	return out


static func _load() -> Dictionary:
	return GameDB.load_db()


static func _entitlements(db: Dictionary) -> Dictionary:
	if not (db.get("entitlements", null) is Dictionary):
		db["entitlements"] = {}
	var ent: Dictionary = db["entitlements"]
	if not (ent.get("owned", null) is Dictionary):
		ent["owned"] = {}
	if not ent.has("test_mode"):
		ent["test_mode"] = true
	return ent


static func owned_map() -> Dictionary:
	return _entitlements(_load()).get("owned", {})


static func entry(pack_id: String) -> Dictionary:
	var owned: Dictionary = owned_map()
	if owned.has(pack_id) and owned[pack_id] is Dictionary:
		return owned[pack_id]
	return {}


static func owns(pack_id: String) -> bool:
	return not entry(pack_id).is_empty()


static func all_owned() -> Array:
	return owned_map().keys()


static func is_test_unlock(pack_id: String) -> bool:
	var e := entry(pack_id)
	if e.is_empty():
		return false
	return bool(e.get("test", false)) or String(e.get("source", "")) in ["test_code", "receipt", "test_billing"]


static func grant(pack_id: String, source: String = "test_code", test: bool = true, note: String = "") -> Dictionary:
	if pack(pack_id).is_empty():
		return {"ok": false, "msg": "Unknown pack."}
	var db := _load()
	var ent := _entitlements(db)
	ent["owned"][pack_id] = {
		"source": source, "test": test or source in ["test_code", "receipt", "test_billing"],
		"note": note, "granted_at": Time.get_datetime_string_from_system(),
	}
	ent["test_mode"] = true
	GameDB.save_db(db)
	return {"ok": true, "pack_id": pack_id, "test_mode": is_test_unlock(pack_id), "msg": "Unlocked: %s (%s)." % [String(pack(pack_id).title), "test mode" if is_test_unlock(pack_id) else "Play Billing"]}


static func revoke(pack_id: String) -> bool:
	var db := _load()
	var ent := _entitlements(db)
	if not ent["owned"].has(pack_id):
		return false
	ent["owned"].erase(pack_id)
	GameDB.save_db(db)
	return true


static func redeem_code(code: String) -> Dictionary:
	var clean := code.strip_edges().to_upper().replace(" ", "")
	if not TEST_CODES.has(clean):
		return {"ok": false, "msg": "That code is not valid. Test codes end in -TEST."}
	var target := String(TEST_CODES[clean])
	if target == "*":
		for pid in pack_ids():
			grant(pid, "test_code", true, clean)
		return {"ok": true, "pack_id": "*", "test_mode": true, "msg": "Test mode: all packs unlocked locally."}
	var res := grant(target, "test_code", true, clean)
	if bool(res.ok):
		res["msg"] = "Test mode: %s unlocked with a local code." % String(pack(target).title)
	return res


static func import_receipt_text(text: String) -> Dictionary:
	# A receipt file is JSON: {"pack_id": "world_tour", "test": true}.
	var parsed: Variant = JSON.parse_string(text)
	if parsed is String:
		return redeem_code(String(parsed))
	if not (parsed is Dictionary):
		return {"ok": false, "msg": "Receipt is not valid JSON."}
	var pid := String(parsed.get("pack_id", ""))
	if pid == "" and parsed.has("pack_ids") and parsed["pack_ids"] is Array:
		var ok_all := true
		for p in parsed["pack_ids"]:
			if not bool(grant(String(p), "receipt", true, "receipt file").ok):
				ok_all = false
		return {"ok": ok_all, "pack_id": "*", "test_mode": true, "msg": "Test mode: receipt packs unlocked locally."}
	if pack(pid).is_empty():
		return {"ok": false, "msg": "Receipt names an unknown pack."}
	var res := grant(pid, "receipt", bool(parsed.get("test", true)), "receipt file")
	if bool(res.ok):
		res["msg"] = "Test mode: %s unlocked from a receipt file." % String(pack(pid).title)
	return res


static func scan_receipts() -> int:
	# Look in user://receipts for *.json receipt files and unlock what they name.
	var count := 0
	var dir := DirAccess.open(RECEIPT_DIR)
	if dir == null:
		return 0
	for fname in dir.get_files():
		if not fname.ends_with(".json"):
			continue
		var f := FileAccess.open(RECEIPT_DIR + "/" + fname, FileAccess.READ)
		if f == null:
			continue
		var txt := f.get_as_text()
		f.close()
		if bool(import_receipt_text(txt).get("ok", false)):
			count += 1
	return count


static func test_code_list() -> Array:
	return TEST_CODES.keys()


static func extra_slots() -> int:
	return 1 if owns("rewards") else 0


static func has(state: Variant, pack_id: String) -> bool:
	if state == null:
		return false
	return owns(pack_id)
