class_name GameState
extends RefCounted
## Complete save-game state for one player. All data here is serialisable with
## var_to_str and survives app restarts.

const VERSION := 1
const START_FIELD := 40

var version: int = VERSION
var seed_value: int = 1
var slot: int = 1
var day: int = 1
var player: Dictionary = {}
var season: Dictionary = {}
var npcs: Dictionary = {}
var feed: Array = []
var headlines: Array = []
var legacy: Dictionary = {}
var history: Array = []
var daily: Dictionary = {}
var streak: Dictionary = {}
var flags: Dictionary = {}
var created_at: String = ""


static func new_game(slot_num: int, profile: Dictionary, seed_value: int = 0) -> GameState:
	var gs := GameState.new()
	gs.slot = slot_num
	gs.seed_value = seed_value if seed_value != 0 else int(Time.get_unix_time_from_system()) % 2147483647
	if gs.seed_value == 0:
		gs.seed_value = 424242
	gs.created_at = Time.get_datetime_string_from_system()
	gs.day = 1
	var r := Util.rng(gs.seed_value, "player", 1)
	var city := String(profile.get("city", "Johannesburg"))
	var region := String(profile.get("region", WorldData.CITY_REGION.get(city, "GP")))
	var voice := String(profile.get("voice_type", "Mezzo"))
	var genre := String(profile.get("genre", "Pop"))
	var genre_prof := {}
	for g in WorldData.GENRES:
		genre_prof[g] = 28 if g == genre else 12
	gs.player = {
		"name": String(profile.get("name", "New Star")), "city": city, "region": region,
		"voice_type": voice, "genre": genre, "archetype": "The Hopeful",
		"traits": Util.pick_unique(r, WorldData.TRAITS, 3),
		"stats": {"vocal": 56.0, "breath": 54.0, "dance": 50.0, "charisma": 58.0, "nerve": 52.0},
		"energy": 100.0, "burnout": 0.0, "strain": 0.0, "voice_lost_days": 0,
		"fans": 300, "reputation": 5, "likeability": 62, "money": 1500, "streams": 0,
		"scandal_heat": 0, "genre_prof": genre_prof, "status": "contesting",
		"wins": 0, "season_titles": [], "trophies": [], "cars": [],
		"record_deal": {}, "deal_offers": [], "deal_negotiated": false,
		"manager_id": "", "lawyer_id": "", "lawyer_retained": false,
		"endorsement_offers": [], "endorsements": [], "releases": [], "tours": [], "albums": [],
		"ledger": [], "career_log": [], "events_done": 0, "performances": [],
		"last_song": "", "last_score": 0.0, "best_score": 0.0, "rival_id": "",
	}
	gs.npcs = {}
	gs.feed = []
	gs.headlines = []
	gs.legacy = {"winners": [], "records": {"highest_score": {}, "highest_vote_share": {}, "biggest_fanbase": {}}, "rivalries": []}
	gs.history = []
	gs.streak = {"count": 0, "best": 0, "last_day": 0}
	gs.flags = {}
	gs.daily = {}
	gs.season = {}
	SeasonFlow.start_season(gs, 1, 1, "", true)
	return gs


func to_dict() -> Dictionary:
	return {
		"version": version, "seed_value": seed_value, "slot": slot, "day": day,
		"player": player.duplicate(true), "season": season.duplicate(true), "npcs": npcs.duplicate(true),
		"feed": feed.duplicate(true), "headlines": headlines.duplicate(true), "legacy": legacy.duplicate(true),
		"history": history.duplicate(true), "daily": daily.duplicate(true), "streak": streak.duplicate(true),
		"flags": flags.duplicate(true), "created_at": created_at,
	}


static func from_dict(d: Dictionary) -> GameState:
	var gs := GameState.new()
	gs.version = int(d.get("version", 1))
	gs.seed_value = int(d.get("seed_value", 1))
	gs.slot = int(d.get("slot", 1))
	gs.day = int(d.get("day", 1))
	gs.player = d.get("player", {})
	gs.season = d.get("season", {})
	gs.npcs = d.get("npcs", {})
	gs.feed = d.get("feed", [])
	gs.headlines = d.get("headlines", [])
	gs.legacy = d.get("legacy", {})
	gs.history = d.get("history", [])
	gs.daily = d.get("daily", {})
	gs.streak = d.get("streak", {"count": 0, "best": 0, "last_day": 0})
	gs.flags = d.get("flags", {})
	gs.created_at = String(d.get("created_at", ""))
	return gs


func new_daily(for_day: int) -> Dictionary:
	var r := Util.rng(seed_value, "daily", for_day)
	var pool: Array = []
	for g in WorldData.DAILY_GOALS:
		if g == "mentor":
			if not season.get("mentor_id", "") == "":
				pool.append(g)
		else:
			pool.append(g)
	var picks := Util.pick_unique(r, pool, 3)
	var goals: Array = []
	for g in picks:
		goals.append({"id": g, "label": WorldData.GOAL_LABELS[g], "done": false})
	return {"day": for_day, "goals": goals, "ap": 3, "ap_max": 3, "bonus_claimed": false}


func mark_goal(goal_id: String) -> void:
	for g in daily.get("goals", []):
		if g.id == goal_id:
			g["done"] = true


func goals_done_count() -> int:
	var n := 0
	for g in daily.get("goals", []):
		if bool(g.get("done", false)):
			n += 1
	return n


func all_goals_done() -> bool:
	return goals_done_count() >= 3


func spend_ap(n: int = 1) -> bool:
	if int(daily.get("ap", 0)) < n:
		return false
	daily["ap"] = int(daily.ap) - n
	return true


func has_ap(n: int = 1) -> bool:
	return int(daily.get("ap", 0)) >= n and not season.get("over", false) or (int(daily.get("ap", 0)) >= n and bool(season.get("over", false)))


func add_money(amount: int, reason: String) -> void:
	player["money"] = int(player.get("money", 0)) + amount
	var ledger: Array = player.get("ledger", [])
	ledger.append({"day": day, "season": int(season.get("number", 1)), "amount": amount, "reason": reason, "balance": int(player.money)})
	while ledger.size() > 90:
		ledger.pop_front()
	player["ledger"] = ledger


func add_fans(delta: int) -> int:
	var new_fans := maxi(0, int(player.get("fans", 0)) + delta)
	player["fans"] = new_fans
	_maybe_record("biggest_fanbase", new_fans, "fans")
	return new_fans


func add_like(delta: int) -> void:
	player["likeability"] = clampi(int(player.get("likeability", 50)) + delta, 0, 100)


func add_rep(delta: int) -> void:
	player["reputation"] = clampi(int(player.get("reputation", 0)) + delta, -100, 100)


func add_scandal(delta: int) -> void:
	player["scandal_heat"] = clampi(int(player.get("scandal_heat", 0)) + delta, 0, 10)


func change_stat(stat: String, delta: float) -> void:
	if stat in ["energy", "burnout", "strain"]:
		player[stat] = clampf(float(player.get(stat, 0.0)) + delta, 0.0, 100.0)
	elif player.get("stats", {}).has(stat):
		player.stats[stat] = clampf(float(player.stats[stat]) + delta, 0.0, 100.0)


func log_career(text: String) -> void:
	var log: Array = player.get("career_log", [])
	log.append({"day": day, "season": int(season.get("number", 1)), "text": text})
	while log.size() > 60:
		log.pop_front()
	player["career_log"] = log


func add_headline(text: String, kind: String = "news") -> void:
	headlines.push_front({"day": day, "season": int(season.get("number", 1)), "text": text, "kind": kind})
	while headlines.size() > 70:
		headlines.pop_back()


func add_feed_post(author_id: String, author_name: String, handle: String, text: String, kind: String = "post", likes: int = 0, comments: int = 0) -> Dictionary:
	var post := {"id": feed.size() + 1, "day": day, "season": int(season.get("number", 1)), "author_id": author_id, "author": author_name, "handle": handle, "text": text, "kind": kind, "likes": maxi(0, likes), "comments": maxi(0, comments)}
	feed.push_front(post)
	while feed.size() > 140:
		feed.pop_back()
	return post


func add_news(text: String, kind: String = "news") -> void:
	add_headline(text, kind)
	add_feed_post("idolstar", "Idol Star", "@idolstar", text, kind, 120, 18)


func active_npcs() -> Array:
	var out: Array = []
	for id in season.get("active", []):
		if npcs.has(id):
			out.append(npcs[id])
	return out


func season_npcs(role: String) -> Array:
	var out: Array = []
	for id in npcs.keys():
		var npc: Dictionary = npcs[id]
		if npc.get("role", "") == role and int(npc.get("season", 0)) == int(season.get("number", 1)):
			out.append(npc)
	return out


func judges() -> Array:
	var out: Array = []
	for id in season.get("judges", []):
		if npcs.has(id):
			out.append(npcs[id])
	return out


func mentors() -> Array:
	var out: Array = []
	for id in season.get("mentors", []):
		if npcs.has(id):
			out.append(npcs[id])
	return out


func field_total() -> int:
	return int(season.get("active", []).size()) + (1 if is_player_active() else 0)


func is_player_active() -> bool:
	return player.get("status", "") == "contesting" and not bool(season.get("over", false))


func _maybe_record(record_key: String, value: float, unit: String) -> void:
	var records: Dictionary = legacy.get("records", {})
	var cur: Dictionary = records.get(record_key, {})
	if cur.is_empty() or value > float(cur.get("value", 0.0)):
		records[record_key] = {"name": player.get("name", "You"), "npc_id": "player", "value": value, "unit": unit, "season": int(season.get("number", 1)), "day": day, "is_player": true}
		legacy["records"] = records


func record_score(score: float, song_title: String) -> bool:
	var records: Dictionary = legacy.get("records", {})
	var cur: Dictionary = records.get("highest_score", {})
	if cur.is_empty() or score > float(cur.get("value", 0.0)):
		records["highest_score"] = {"name": player.get("name", "You"), "npc_id": "player", "value": score, "song": song_title, "unit": "score", "season": int(season.get("number", 1)), "day": day, "is_player": true}
		legacy["records"] = records
		player["best_score"] = maxf(float(player.get("best_score", 0.0)), score)
		return true
	return false


func record_vote_share(share: float, name: String, npc_id: String) -> bool:
	var records: Dictionary = legacy.get("records", {})
	var cur: Dictionary = records.get("highest_vote_share", {})
	if cur.is_empty() or share > float(cur.get("value", 0.0)):
		records["highest_vote_share"] = {"name": name, "npc_id": npc_id, "value": share, "unit": "share", "season": int(season.get("number", 1)), "day": day, "is_player": npc_id == "player"}
		legacy["records"] = records
		return true
	return false
