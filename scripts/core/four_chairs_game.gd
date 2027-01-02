class_name FourChairsGame
extends RefCounted
## "Four Chairs" side mode: the player is a coach. Blind auditions (turn, block,
## team cap), battles, steals, knockouts, live playoffs, coach saves, an instant
## save by public vote, a finale, and endless side seasons. Saved separately.

const TEAM_CAP := 6
const SAVE_PATH := "user://four_chairs.sav"
const POOL_SIZE := 28
const NPC_COACHES := [
	{"id": 1, "name": "Coach Nova", "title": "Pop Hitmaker", "genres": ["Pop", "Dance", "R&B"], "rep": 1.0},
	{"id": 2, "name": "Coach Zuko", "title": "Amapiano King", "genres": ["Amapiano", "Dance", "Afro-Pop"], "rep": 1.06},
	{"id": 3, "name": "Coach Thabi", "title": "Soul Legend", "genres": ["Soul", "Gospel", "R&B"], "rep": 1.08},
]

var season_no: int = 1
var seed_value: int = 1
var coach_name: String = "Coach You"
var stage: String = "blind"
var coaches: Array = []
var pool: Array = []
var artists: Dictionary = {}
var pool_idx: int = 0
var teams: Dictionary = {"0": [], "1": [], "2": [], "3": []}
var blocks_left: Dictionary = {"0": 1, "1": 1, "2": 1, "3": 1}
var steal_left: Dictionary = {"0": 1, "1": 1, "2": 1, "3": 1}
var steal_candidates: Array = []
var log: Array = []
var history: Array = []
var champions: Array = []
var seq: int = 0
var player_battles: Array = []
var battle_bye: String = ""
var battle_idx: int = 0
var player_knockouts: Array = []
var knockout_bye: String = ""
var knockout_idx: int = 0
var playoff_table: Array = []
var auto_finalists: Array = []
var coach_saved: Array = []
var pending_player_save_options: Array = []
var instant_candidates: Array = []
var finalists: Array = []
var instant_winner: String = ""
var finale_table: Array = []
var champion_id: String = ""


static func game_round(season: int, seed_in: int, name: String) -> FourChairsGame:
	var g := FourChairsGame.new()
	g.season_no = season
	g.seed_value = seed_in if seed_in != 0 else int(Time.get_unix_time_from_system()) % 2147483647
	if g.seed_value == 0:
		g.seed_value = 24680
	g.coach_name = name if name.strip_edges() != "" else "Coach You"
	g._setup()
	return g


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


static func load_or_new() -> FourChairsGame:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = str_to_var(f.get_as_text())
			f.close()
			if parsed is Dictionary and parsed.has("stage"):
				var g := FourChairsGame.from_dict(parsed)
				if g != null:
					return g
	return game_round(1, 0, "Coach You")


static func from_dict(d: Dictionary) -> FourChairsGame:
	var g := FourChairsGame.new()
	g.season_no = int(d.get("season_no", 1))
	g.seed_value = int(d.get("seed_value", 1))
	g.coach_name = String(d.get("coach_name", "Coach You"))
	g.stage = String(d.get("stage", "blind"))
	g.coaches = d.get("coaches", [])
	g.pool = d.get("pool", [])
	g.artists = d.get("artists", {})
	g.pool_idx = int(d.get("pool_idx", 0))
	g.teams = d.get("teams", {"0": [], "1": [], "2": [], "3": []})
	g.blocks_left = d.get("blocks_left", {"0": 1, "1": 1, "2": 1, "3": 1})
	g.steal_left = d.get("steal_left", {"0": 1, "1": 1, "2": 1, "3": 1})
	g.steal_candidates = d.get("steal_candidates", [])
	g.log = d.get("log", [])
	g.history = d.get("history", [])
	g.champions = d.get("champions", [])
	g.seq = int(d.get("seq", 0))
	g.player_battles = d.get("player_battles", [])
	g.battle_bye = String(d.get("battle_bye", ""))
	g.battle_idx = int(d.get("battle_idx", 0))
	g.player_knockouts = d.get("player_knockouts", [])
	g.knockout_bye = String(d.get("knockout_bye", ""))
	g.knockout_idx = int(d.get("knockout_idx", 0))
	g.playoff_table = d.get("playoff_table", [])
	g.auto_finalists = d.get("auto_finalists", [])
	g.coach_saved = d.get("coach_saved", [])
	g.pending_player_save_options = d.get("pending_player_save_options", [])
	g.instant_candidates = d.get("instant_candidates", [])
	g.finalists = d.get("finalists", [])
	g.instant_winner = String(d.get("instant_winner", ""))
	g.finale_table = d.get("finale_table", [])
	g.champion_id = String(d.get("champion_id", ""))
	return g


func to_dict() -> Dictionary:
	return {
		"season_no": season_no, "seed_value": seed_value, "coach_name": coach_name, "stage": stage,
		"coaches": coaches, "pool": pool, "artists": artists, "pool_idx": pool_idx, "teams": teams,
		"blocks_left": blocks_left, "steal_left": steal_left, "steal_candidates": steal_candidates,
		"log": log, "history": history, "champions": champions, "seq": seq, "player_battles": player_battles,
		"battle_bye": battle_bye, "battle_idx": battle_idx, "player_knockouts": player_knockouts,
		"knockout_bye": knockout_bye, "knockout_idx": knockout_idx, "playoff_table": playoff_table,
		"auto_finalists": auto_finalists, "coach_saved": coach_saved, "pending_player_save_options": pending_player_save_options,
		"instant_candidates": instant_candidates, "finalists": finalists, "instant_winner": instant_winner,
		"finale_table": finale_table, "champion_id": champion_id,
	}


func save() -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(var_to_str(to_dict()))
	f.close()
	return true


func _rng(tag: String) -> RandomNumberGenerator:
	seq += 1
	return Util.rng(seed_value, "fc_%s_s%d" % [tag, season_no], seq)


func _add_log(line: String) -> void:
	log.append(line)
	while log.size() > 60:
		log.pop_front()


func _setup() -> void:
	var rng := _rng("setup")
	coaches = [{"id": 0, "name": coach_name, "title": "Rookie Coach", "genres": ["Pop", "R&B", "Afro-Pop"], "rep": 1.0}]
	for c in NPC_COACHES:
		coaches.append(c.duplicate(true))
	teams = {"0": [], "1": [], "2": [], "3": []}
	blocks_left = {"0": 1, "1": 1, "2": 1, "3": 1}
	steal_left = {"0": 1, "1": 1, "2": 1, "3": 1}
	artists = {}
	pool = []
	pool_idx = 0
	steal_candidates = []
	player_battles = []
	player_knockouts = []
	playoff_table = []
	auto_finalists = []
	coach_saved = []
	pending_player_save_options = []
	instant_candidates = []
	finalists = []
	finale_table = []
	champion_id = ""
	battle_idx = 0
	knockout_idx = 0
	stage = "blind"
	var used := {}
	for i in range(POOL_SIZE):
		var arch: Dictionary = Util.pick(rng, PeopleData.ARCHETYPES)
		var nm := NPCFactory.unique_name(rng, used)
		var region_idx := rng.randi_range(0, WorldData.REGION_KEYS.size() - 1)
		var region: String = WorldData.REGION_KEYS[region_idx]
		var voice: String = String(Util.pick(rng, arch.voice)) if not arch.voice.is_empty() else String(Util.pick(rng, WorldData.VOICE_ORDER))
		var stats := {}
		for k in ["vocal", "breath", "dance", "charisma", "nerve"]:
			stats[k] = int(clampf(float(rng.randi_range(40, 70) + int(arch.mods.get(k, 0))), 24.0, 88.0))
		var fmt := {"name": nm, "city": String(Util.pick(rng, WorldData.CITIES)), "region_name": WorldData.REGIONS[region].name, "genre": arch.genre}
		var id := "fc_s%d_%d" % [season_no, i]
		var a := {
			"id": id, "name": nm, "handle": NPCFactory.handle_for(nm), "archetype": arch.title, "archetype_key": arch.key,
			"genre": arch.genre, "voice_type": voice, "region": region, "age": rng.randi_range(18, 35), "stats": stats,
			"fans": rng.randi_range(150, 1600), "likeability": rng.randi_range(45, 76),
			"traits": Util.pick_unique(rng, arch.traits + WorldData.TRAITS, 3),
			"story": String(Util.pick(rng, arch.bios)).format(fmt), "goal": String(Util.pick(rng, arch.goals)).format(fmt),
			"blind_score": 0.0, "team": -1, "alive": true, "eliminated_stage": "",
		}
		a["blind_score"] = clampf(_weighted(a.stats) * 0.62 + rng.randf_range(-7.0, 7.0) + 2.0, 25.0, 92.0)
		artists[id] = a
		pool.append(id)
	log = []
	var last_hist: Array = history
	var last_champs: Array = champions
	_add_log("Season %d of Four Chairs. Four coaches. Twenty-eight voices. Teams hold six artists each." % season_no)
	# preserve rolling history/champions on new side season
	history = last_hist
	champions = last_champs


func new_season(name: String = "") -> FourChairsGame:
	var old_hist := history.duplicate(true)
	var old_champs := champions.duplicate(true)
	var old_log := log.duplicate()
	var g := FourChairsGame.game_round(season_no + 1, 0, name if name != "" else coach_name)
	g.history = old_hist
	g.champions = old_champs
	var tail: Array = old_log.slice(maxi(0, old_log.size() - 8), old_log.size())
	for line in tail:
		g.log.push_front(String(line))
	g.stage = "blind"
	return g


func _weighted(st: Dictionary) -> float:
	return 0.36 * float(st.get("vocal", 50)) + 0.20 * float(st.get("breath", 50)) + 0.14 * float(st.get("dance", 50)) + 0.16 * float(st.get("charisma", 50)) + 0.14 * float(st.get("nerve", 50))


func _pair_team(ids: Array, rng: RandomNumberGenerator) -> Dictionary:
	var shuffled := Util.shuffle(rng, ids)
	var pairs: Array = []
	var i := 0
	while i + 1 < shuffled.size():
		pairs.append([shuffled[i], shuffled[i + 1]])
		i += 2
	var bye := String(shuffled[i]) if i < shuffled.size() else ""
	return {"pairs": pairs, "bye": bye}


func blind_current() -> Dictionary:
	if stage != "blind" or pool_idx >= pool.size():
		return {}
	return artists[pool[pool_idx]]


func _npc_turn(cid: int, artist: Dictionary, rng: RandomNumberGenerator) -> bool:
	if teams[str(cid)].size() >= TEAM_CAP:
		return false
	var coach: Dictionary = coaches[cid]
	var need := 43.0 + float(teams[str(cid)].size()) * 3.5
	var sc := float(artist.blind_score) + (8.0 if String(artist.genre) in coach.genres else 0.0) + (4.0 if teams[str(cid)].is_empty() else 0.0) + rng.randf_range(-9.0, 9.0)
	return sc >= need


func submit_blind(action: String, block_coach: int = -1) -> Dictionary:
	if stage != "blind":
		return {"ok": false, "msg": "Blind auditions are not running."}
	if pool_idx >= pool.size():
		_finish_blind()
		return {"ok": true, "msg": "Blind auditions are over.", "blind_done": true}
	var artist: Dictionary = artists[pool[pool_idx]]
	var rng := _rng("blind")
	var lines: Array = []
	var wants_turn := action == "turn" or action == "block"
	var full: bool = teams["0"].size() >= TEAM_CAP
	if action == "block":
		if full:
			return {"ok": false, "msg": "Your team is full. You cannot turn or block."}
		if int(blocks_left["0"]) <= 0:
			return {"ok": false, "msg": "You have already used your block this blind stage."}
		if block_coach < 1 or block_coach > 3:
			return {"ok": false, "msg": "Choose a rival coach to block."}
	var player_turns: bool = wants_turn and not full
	var blocked := {}
	if player_turns and action == "block":
		blocks_left["0"] = int(blocks_left["0"]) - 1
		blocked[str(block_coach)] = true
		lines.append("You slam the block button on %s." % String(coaches[block_coach].name))
	var npc_turns := {}
	for cid in [1, 2, 3]:
		npc_turns[cid] = _npc_turn(cid, artist, rng)
	# a rival coach may block the player if the player is also turning
	if player_turns:
		for cid in [1, 2, 3]:
			if npc_turns[cid] and int(blocks_left[str(cid)]) > 0 and not blocked.has("0") and rng.randf() < 0.16:
				blocks_left[str(cid)] = int(blocks_left[str(cid)]) - 1
				blocked["0"] = true
				lines.append("%s blocks you! Your chair will not count." % String(coaches[cid].name))
				break
	if blocked.has("0"):
		player_turns = false
	var turned: Array = []
	if player_turns:
		turned.append(0)
	for cid in [1, 2, 3]:
		if bool(npc_turns[cid]) and not blocked.has(str(cid)):
			turned.append(cid)
		elif bool(npc_turns[cid]) and blocked.has(str(cid)):
			lines.append("%s presses the button, but the block cancels the turn." % String(coaches[cid].name))
	var chosen := -1
	if turned.is_empty():
		artist.alive = false
		artist["eliminated_stage"] = "blind"
		lines.append("No chair turned for %s. The audition ends there." % String(artist.name))
	else:
		var best_val := -1e9
		for cid in turned:
			var coach: Dictionary = coaches[cid]
			var appeal := float(artist.blind_score) * 0.45 + (10.0 if String(artist.genre) in coach.genres else 0.0) + float(coach.rep) * 10.0 + rng.randf_range(-8.0, 8.0) + (4.0 if cid == 0 else 0.0)
			if appeal > best_val:
				best_val = appeal
				chosen = cid
		artist["team"] = chosen
		teams[str(chosen)].append(artist.id)
		if chosen == 0:
			lines.append("%s picks YOU! %s joins your team." % [String(artist.name), String(artist.name)])
		else:
			lines.append("%s picks %s (%s)." % [String(artist.name), String(coaches[chosen].name), String(coaches[chosen].title)])
	var turned_names: Array = []
	for cid in turned:
		turned_names.append(String(coaches[cid].name))
	pool_idx += 1
	for line in lines:
		_add_log(line)
	var blind_done := pool_idx >= pool.size()
	if blind_done:
		_finish_blind()
	return {"ok": true, "msg": " ".join(lines), "chosen": chosen, "chosen_name": String(coaches[chosen].name) if chosen >= 0 else "No coach", "turned": turned_names, "blocked": blocked.keys(), "blind_done": blind_done, "artist_id": artist.id}


func _finish_blind() -> void:
	if stage != "blind":
		return
	# make sure every team has at least two artists so the battles can run
	for cid in [0, 1, 2, 3]:
		while teams[str(cid)].size() < 2:
			var best_id := ""
			var best_score := -1e9
			for aid in pool:
				var a: Dictionary = artists[aid]
				if int(a.team) == -1:
					var sc := float(a.blind_score) + (6.0 if String(a.genre) in coaches[cid].genres else 0.0)
					if sc > best_score:
						best_score = sc
						best_id = aid
			if best_id == "":
				break
			var pick: Dictionary = artists[best_id]
			pick.alive = true
			pick["eliminated_stage"] = ""
			pick["team"] = cid
			teams[str(cid)].append(best_id)
			if cid == 0:
				_add_log("Late pick: %s joins your team to complete the battle card." % String(pick.name))
			else:
				_add_log("%s adds late pick %s to complete the battle card." % [String(coaches[cid].name), String(pick.name)])
	stage = "battle_intro"
	var sizes: Array = []
	for cid in [0, 1, 2, 3]:
		sizes.append("%s %d" % [String(coaches[cid].name), teams[str(cid)].size()])
	_add_log("Blind auditions are over. Teams: " + ", ".join(sizes) + ".")
	save()


func _battle_winner(a: Dictionary, b: Dictionary, rng: RandomNumberGenerator) -> String:
	var sa := _weighted(a.stats) * 0.55 + float(a.blind_score) * 0.25 + rng.randf_range(-8.0, 8.0)
	var sb := _weighted(b.stats) * 0.55 + float(b.blind_score) * 0.25 + rng.randf_range(-8.0, 8.0)
	return String(a.id) if sa >= sb else String(b.id)


func enter_battles() -> Dictionary:
	if stage != "battle_intro":
		return {"ok": false, "msg": "Battles are not ready."}
	var rng := _rng("battles")
	var lines: Array = []
	var new_npc_teams := {"1": [], "2": [], "3": []}
	var steal_in := {"1": [], "2": [], "3": []}
	for cid in [1, 2, 3]:
		var info := _pair_team(teams[str(cid)].duplicate(), rng)
		if String(info.bye) != "":
			new_npc_teams[str(cid)].append(info.bye)
		for pair in info.pairs:
			var a: Dictionary = artists[pair[0]]
			var b: Dictionary = artists[pair[1]]
			var winner_id := _battle_winner(a, b, rng)
			var loser: Dictionary = b if winner_id == String(a.id) else a
			new_npc_teams[str(cid)].append(winner_id)
			var thief := -1
			var best_thief := -1e9
			for other in [1, 2, 3]:
				if other == cid:
					continue
				if int(steal_left[str(other)]) <= 0:
					continue
				if new_npc_teams[str(other)].size() + steal_in[str(other)].size() >= TEAM_CAP:
					continue
				var chance := 0.34 + (0.20 if String(loser.genre) in coaches[other].genres else 0.0) + (0.15 if float(loser.blind_score) >= 60.0 else 0.0)
				if rng.randf() < chance:
					var val := rng.randf() + (0.3 if String(loser.genre) in coaches[other].genres else 0.0)
					if val > best_thief:
						best_thief = val
						thief = other
			if thief != -1:
				steal_left[str(thief)] = int(steal_left[str(thief)]) - 1
				steal_in[str(thief)].append(loser.id)
				loser["team"] = thief
				lines.append("%s steals %s from %s!" % [String(coaches[thief].name), String(loser.name), String(coaches[cid].name)])
			else:
				loser.alive = false
				loser["eliminated_stage"] = "battle"
				loser["team"] = -1
				steal_candidates.append(loser.id)
				lines.append("%s wins the battle. %s goes home (for now)." % [String(artists[winner_id].name), String(loser.name)])
	for cid in [1, 2, 3]:
		var combined: Array = new_npc_teams[str(cid)] + steal_in[str(cid)]
		teams[str(cid)] = combined
	# player battles wait for choices
	var info0 := _pair_team(teams["0"].duplicate(), rng)
	player_battles = info0.pairs
	battle_bye = String(info0.bye)
	teams["0"] = [battle_bye] if battle_bye != "" else []
	battle_idx = 0
	stage = "battles"
	lines.append("Your battle card: %d pair(s).%s" % [player_battles.size(), (" %s gets a bye." % String(artists[battle_bye].name)) if battle_bye != "" else ""])
	for line in lines:
		_add_log(line)
	if player_battles.is_empty():
		_after_player_battles()
	return {"ok": true, "msg": " ".join(lines), "npc_battles": 0}


func _after_player_battles() -> void:
	if int(steal_left["0"]) > 0 and teams["0"].size() < TEAM_CAP and not steal_candidates.is_empty():
		stage = "battle_steal"
		_add_log("Steal window: one losing artist from the other battles is available.")
	else:
		stage = "knockout_intro"
		_add_log("Battles are over. Next: knockouts.")


func current_battle() -> Dictionary:
	if stage != "battles" or battle_idx >= player_battles.size():
		return {}
	var pair: Array = player_battles[battle_idx]
	return {"index": battle_idx, "total": player_battles.size(), "a": artists[pair[0]], "b": artists[pair[1]]}


func submit_battle(winner_id: String) -> Dictionary:
	var cur := current_battle()
	if cur.is_empty():
		return {"ok": false, "msg": "No battle is waiting."}
	var a: Dictionary = cur.a
	var b: Dictionary = cur.b
	if winner_id != String(a.id) and winner_id != String(b.id):
		return {"ok": false, "msg": "Pick one of the two artists in this battle."}
	var winner: Dictionary = a if winner_id == String(a.id) else b
	var loser: Dictionary = b if winner_id == String(a.id) else a
	var rng := _rng("battle_pick")
	var lines: Array = []
	if not (winner.id in teams["0"]):
		teams["0"].append(winner.id)
	winner["team"] = 0
	var thief := -1
	var best_thief := -1e9
	for cid in [1, 2, 3]:
		if int(steal_left[str(cid)]) <= 0 or teams[str(cid)].size() >= TEAM_CAP:
			continue
		var chance := 0.34 + (0.22 if String(loser.genre) in coaches[cid].genres else 0.0) + (0.15 if float(loser.blind_score) >= 60.0 else 0.0)
		if rng.randf() < chance:
			var val := rng.randf() + (0.3 if String(loser.genre) in coaches[cid].genres else 0.0)
			if val > best_thief:
				best_thief = val
				thief = cid
	var stolen_by := ""
	if thief != -1:
		steal_left[str(thief)] = int(steal_left[str(thief)]) - 1
		teams[str(thief)].append(loser.id)
		loser["team"] = thief
		loser.alive = true
		stolen_by = String(coaches[thief].name)
		lines.append("You pick %s. %s steals %s before you can blink!" % [String(winner.name), stolen_by, String(loser.name)])
	else:
		loser.alive = false
		loser["eliminated_stage"] = "battle"
		loser["team"] = -1
		lines.append("You pick %s. %s is eliminated." % [String(winner.name), String(loser.name)])
	battle_idx += 1
	for line in lines:
		_add_log(line)
	var done := battle_idx >= player_battles.size()
	if done:
		_after_player_battles()
	return {"ok": true, "msg": " ".join(lines), "done": done, "stolen_by": stolen_by, "winner_id": winner.id}


func battle_steal_options() -> Array:
	var out: Array = []
	for aid in steal_candidates:
		if artists.has(aid) and bool(artists[aid].alive):
			out.append(artists[aid])
	return out


func choose_battle_steal(artist_id: String = "") -> Dictionary:
	if stage != "battle_steal":
		return {"ok": false, "msg": "The steal window is closed."}
	var lines: Array = []
	if artist_id != "":
		if not (artist_id in steal_candidates) or not artists.has(artist_id):
			return {"ok": false, "msg": "That artist is not available to steal."}
		if int(steal_left["0"]) <= 0 or teams["0"].size() >= TEAM_CAP:
			return {"ok": false, "msg": "You cannot steal right now."}
		var a: Dictionary = artists[artist_id]
		steal_left["0"] = int(steal_left["0"]) - 1
		teams["0"].append(artist_id)
		a["team"] = 0
		a.alive = true
		steal_candidates.erase(artist_id)
		lines.append("You use your steal on %s!" % String(a.name))
	else:
		lines.append("You save your steal.")
	for aid in steal_candidates:
		if artists.has(aid):
			var c: Dictionary = artists[aid]
			if int(c.team) < 0 or not (c.id in teams.get(str(c.team), [])):
				if not (c.id in teams["0"]):
					c.alive = false
					c["eliminated_stage"] = "battle"
					c["team"] = -1
	steal_candidates = []
	stage = "knockout_intro"
	_add_log("Battles are over. Next: knockouts.")
	for line in lines:
		_add_log(line)
	return {"ok": true, "msg": " ".join(lines), "stolen": artist_id}


func enter_knockouts() -> Dictionary:
	if stage != "knockout_intro":
		return {"ok": false, "msg": "Knockouts are not ready."}
	var rng := _rng("knockouts")
	var lines: Array = []
	for cid in [1, 2, 3]:
		var info := _pair_team(teams[str(cid)].duplicate(), rng)
		var keep: Array = []
		if String(info.bye) != "":
			keep.append(info.bye)
		for pair in info.pairs:
			var a: Dictionary = artists[pair[0]]
			var b: Dictionary = artists[pair[1]]
			var sa := _weighted(a.stats) * 0.6 + float(a.blind_score) * 0.2 + rng.randf_range(-8.0, 8.0)
			var sb := _weighted(b.stats) * 0.6 + float(b.blind_score) * 0.2 + rng.randf_range(-8.0, 8.0)
			var winner: Dictionary = a if sa >= sb else b
			var loser: Dictionary = b if sa >= sb else a
			keep.append(winner.id)
			loser.alive = false
			loser["eliminated_stage"] = "knockout"
			loser["team"] = -1
		teams[str(cid)] = keep
	var info0 := _pair_team(teams["0"].duplicate(), rng)
	player_knockouts = info0.pairs
	knockout_bye = String(info0.bye)
	teams["0"] = [knockout_bye] if knockout_bye != "" else []
	knockout_idx = 0
	stage = "knockouts"
	lines.append("Knockout round: win and you move to the live playoffs. Lose and you go home.")
	if knockout_bye != "":
		lines.append("%s gets a bye to the live playoffs." % String(artists[knockout_bye].name))
	for line in lines:
		_add_log(line)
	if player_knockouts.is_empty():
		stage = "playoffs_intro"
		_add_log("Knockouts are over. Next: live playoffs.")
		save()
	return {"ok": true, "msg": " ".join(lines)}


func current_knockout() -> Dictionary:
	if stage != "knockouts" or knockout_idx >= player_knockouts.size():
		return {}
	var pair: Array = player_knockouts[knockout_idx]
	return {"index": knockout_idx, "total": player_knockouts.size(), "a": artists[pair[0]], "b": artists[pair[1]]}


func submit_knockout(winner_id: String) -> Dictionary:
	var cur := current_knockout()
	if cur.is_empty():
		return {"ok": false, "msg": "No knockout is waiting."}
	var a: Dictionary = cur.a
	var b: Dictionary = cur.b
	if winner_id != String(a.id) and winner_id != String(b.id):
		return {"ok": false, "msg": "Pick one of the two artists."}
	var winner: Dictionary = a if winner_id == String(a.id) else b
	var loser: Dictionary = b if winner_id == String(a.id) else a
	if not (winner.id in teams["0"]):
		teams["0"].append(winner.id)
	winner["team"] = 0
	loser.alive = false
	loser["eliminated_stage"] = "knockout"
	loser["team"] = -1
	knockout_idx += 1
	var done := knockout_idx >= player_knockouts.size()
	var msg := "You send %s through. %s is eliminated." % [String(winner.name), String(loser.name)]
	_add_log(msg)
	if done:
		stage = "playoffs_intro"
		_add_log("Knockouts are over. Next: live playoffs.")
		save()
	return {"ok": true, "msg": msg, "done": done}


func _alive_artists() -> Array:
	var out: Array = []
	for aid in artists.keys():
		if bool(artists[aid].alive):
			out.append(artists[aid])
	out.sort_custom(func(a, b): return String(a.id) < String(b.id))
	return out


func _live_score(artist: Dictionary, rng: RandomNumberGenerator, bonus: float = 0.0) -> float:
	return clampf(48.0 + _weighted(artist.stats) * 0.5 + rng.randf_range(-9.0, 9.0) + bonus, 20.0, 99.0)


func _public_raw(artist: Dictionary, perf: float, boost: float = 1.0) -> float:
	return pow(float(artist.fans) + 100.0, 0.5) * (0.55 + 0.9 * (perf / 100.0)) * (0.8 + 0.4 * (float(artist.likeability) / 100.0)) * boost


func _coach_of(artist: Dictionary) -> String:
	return String(coaches[int(artist.team)].name) if int(artist.team) >= 0 else "Free agent"


func _boost_for(a: Dictionary, boost: Dictionary) -> float:
	# The stage performance minigame adds a bounded bonus to the player's artist.
	if boost.is_empty() or String(boost.get("artist_id", "")) != String(a.get("id", "")):
		return 0.0
	return clampf(float(boost.get("bonus", 0.0)), -8.0, 10.0)


func player_alive_ids() -> Array:
	var out: Array = []
	for a in team_of(0):
		out.append(String(a.id))
	return out


func run_playoffs(player_boost: Dictionary = {}) -> Dictionary:
	if stage != "playoffs_intro":
		return {"ok": false, "msg": "Live playoffs are not ready."}
	var rng := _rng("playoffs")
	var alive := _alive_artists()
	if alive.is_empty():
		return {"ok": false, "msg": "No artists remain."}
	var perf_map := {}
	var raw_map := {}
	var sum_raw := 0.0
	var sum_perf := 0.0
	for a in alive:
		var perf := _live_score(a, rng, _boost_for(a, player_boost))
		var raw := _public_raw(a, perf)
		perf_map[a.id] = perf
		raw_map[a.id] = raw
		sum_raw += raw
		sum_perf += perf
	playoff_table = []
	for a in alive:
		var perf_share := float(perf_map[a.id]) / sum_perf
		var pub_share := float(raw_map[a.id]) / sum_raw
		playoff_table.append({"id": a.id, "name": a.name, "coach": _coach_of(a), "coach_id": int(a.team), "genre": a.genre, "fans": int(a.fans), "perf": float(perf_map[a.id]), "public": pub_share, "combined": 0.6 * pub_share + 0.4 * perf_share, "status": ""})
	playoff_table.sort_custom(func(x, y):
		if absf(float(x.combined) - float(y.combined)) < 0.0000001:
			return float(x.public) > float(y.public)
		return float(x.combined) > float(y.combined))
	var n := playoff_table.size()
	var auto_n := clampi(n - 3, 1, 4)
	auto_finalists = []
	finalists = []
	for i in range(auto_n):
		var row: Dictionary = playoff_table[i]
		auto_finalists.append(row.id)
		finalists.append(row.id)
		row["status"] = "auto"
	coach_saved = []
	instant_candidates = []
	# NPC coach saves
	for cid in [1, 2, 3]:
		var best_id := ""
		var best_val := -1.0
		for row in playoff_table:
			if int(row.coach_id) != cid:
				continue
			if row.id in finalists or not bool(artists[row.id].alive):
				continue
			if float(row.combined) > best_val:
				best_val = float(row.combined)
				best_id = String(row.id)
		if best_id != "":
			finalists.append(best_id)
			coach_saved.append(best_id)
			for row in playoff_table:
				if row.id == best_id:
					row["status"] = "coach_save"
			_add_log("%s uses a coach save on %s." % [String(coaches[cid].name), String(artists[best_id].name)])
	# player's coach save options
	pending_player_save_options = []
	for row in playoff_table:
		if int(row.coach_id) == 0 and bool(artists[row.id].alive) and not (row.id in finalists):
			pending_player_save_options.append(row.id)
	stage = "playoff_save"
	if pending_player_save_options.is_empty():
		_add_log("None of your artists are left for a coach save.")
		_after_coach_saves()
		return {"ok": true, "need_save": false, "table": playoff_table}
	return {"ok": true, "need_save": true, "table": playoff_table}


func submit_playoff_save(artist_id: String = "") -> Dictionary:
	if stage != "playoff_save":
		return {"ok": false, "msg": "There is no coach save to make."}
	if artist_id != "":
		if not (artist_id in pending_player_save_options):
			return {"ok": false, "msg": "That artist is not available for your coach save."}
		finalists.append(artist_id)
		coach_saved.append(artist_id)
		for row in playoff_table:
			if row.id == artist_id:
				row["status"] = "coach_save"
		_add_log("Your coach save goes to %s." % String(artists[artist_id].name))
	else:
		_add_log("You keep your coach save in your pocket.")
	pending_player_save_options = []
	_after_coach_saves()
	return {"ok": true, "msg": "Coach saves are locked."}


func _after_coach_saves() -> void:
	instant_candidates = []
	for row in playoff_table:
		if not (row.id in finalists) and bool(artists[row.id].alive):
			instant_candidates.append(row.id)
	instant_candidates.sort_custom(func(a, b):
		var ra := _row_for(a)
		var rb := _row_for(b)
		if absf(float(ra.public) - float(rb.public)) < 0.0000001:
			return String(a) < String(b)
		return float(ra.public) > float(rb.public))
	instant_candidates = instant_candidates.slice(0, mini(3, instant_candidates.size()))
	if instant_candidates.is_empty():
		stage = "finale_intro" if not finalists.is_empty() else "done"
		_add_log("No instant save is needed. The finale is set.")
	else:
		stage = "instant_save"
		_add_log("Instant Save: %s will sing for the public vote." % ", ".join(_names_for(instant_candidates)))
	save()


func _row_for(id: String) -> Dictionary:
	for row in playoff_table:
		if row.id == id:
			return row
	return {}


func _names_for(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		if artists.has(id):
			out.append(String(artists[id].name))
	return out


func instant_save_options() -> Array:
	var out: Array = []
	for id in instant_candidates:
		if artists.has(id):
			out.append(artists[id])
	return out


func resolve_instant_save(player_boost: Dictionary = {}) -> Dictionary:
	if stage != "instant_save":
		return {"ok": false, "msg": "The instant save is not open."}
	var rng := _rng("instant_save")
	var table: Array = []
	var sum_raw := 0.0
	for id in instant_candidates:
		var a: Dictionary = artists[id]
		var perf := _live_score(a, rng, 2.0 + _boost_for(a, player_boost))
		var raw := _public_raw(a, perf, 1.12)
		sum_raw += raw
		table.append({"id": id, "name": a.name, "coach": _coach_of(a), "raw": raw, "perf": perf})
	for row in table:
		row["share"] = float(row.raw) / sum_raw
	table.sort_custom(func(x, y):
		if absf(float(x.share) - float(y.share)) < 0.0000001:
			return String(x.name) < String(y.name)
		return float(x.share) > float(y.share))
	var winner_id := String(table[0].id)
	instant_winner = winner_id
	finalists.append(winner_id)
	for row in table:
		row["saved"] = row.id == winner_id
	for row in playoff_table:
		if row.id == winner_id:
			row["status"] = "instant_save"
	_add_log("Instant Save: the public vote saves %s!" % String(artists[winner_id].name))
	stage = "finale_intro"
	save()
	return {"ok": true, "msg": "Instant Save winner: %s" % String(artists[winner_id].name), "winner": artists[winner_id], "table": table}


func run_finale(player_boost: Dictionary = {}) -> Dictionary:
	if stage != "finale_intro":
		return {"ok": false, "msg": "The finale is not ready."}
	var rng := _rng("finale")
	var ids: Array = []
	for id in finalists:
		if artists.has(id) and bool(artists[id].alive):
			ids.append(id)
	if ids.is_empty():
		return {"ok": false, "msg": "No finalists remain."}
	var raw_map := {}
	var perf_map := {}
	var sum_raw := 0.0
	for id in ids:
		var a: Dictionary = artists[id]
		var perf := _live_score(a, rng, 4.0 + _boost_for(a, player_boost))
		var raw := _public_raw(a, perf, 1.15)
		raw_map[id] = raw
		perf_map[id] = perf
		sum_raw += raw
	finale_table = []
	for id in ids:
		var a2: Dictionary = artists[id]
		finale_table.append({"id": id, "name": a2.name, "coach": _coach_of(a2), "coach_id": int(a2.team), "genre": a2.genre, "fans": int(a2.fans), "perf": float(perf_map[id]), "share": float(raw_map[id]) / sum_raw})
	finale_table.sort_custom(func(x, y):
		if absf(float(x.share) - float(y.share)) < 0.0000001:
			return float(x.perf) > float(y.perf)
		return float(x.share) > float(y.share))
	champion_id = String(finale_table[0].id)
	finale_table[0]["champion"] = true
	champions.append({"season": season_no, "artist_id": champion_id, "name": finale_table[0].name, "coach": finale_table[0].coach, "genre": finale_table[0].genre})
	history.append({"season": season_no, "champion": finale_table[0].name, "coach": finale_table[0].coach, "finalists": _names_for(ids), "instant_save": String(artists[instant_winner].name) if instant_winner != "" and artists.has(instant_winner) else ""})
	stage = "done"
	_add_log("Four Chairs Season %d champion: %s, coached by %s!" % [season_no, String(finale_table[0].name), String(finale_table[0].coach)])
	save()
	return {"ok": true, "champion": artists[champion_id], "table": finale_table, "msg": "Champion: %s" % String(finale_table[0].name)}


func team_of(coach_id: int) -> Array:
	var out: Array = []
	for id in teams.get(str(coach_id), []):
		if artists.has(id) and bool(artists[id].alive):
			out.append(artists[id])
	return out
