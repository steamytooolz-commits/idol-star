class_name Community
extends RefCounted
## Community feed and global seasonal leaderboard. Both work fully offline
## with a local fictional community. Optional cloud sync (for example a free
## Supabase project) is OFF by default and only runs when the player enters
## their own backend URL and anon key in the Community screen. The game never
## needs a backend, a key or a network connection to play.

const SYNC_DEFAULT := {"enabled": false, "url": "", "key": "", "last_sync": "", "status": "offline"}
const BOT_NAMES := ["Lerato M.", "Sipho K.", "Anika P.", "Tumi B.", "Chad v. R.", "Nomsa D.", "Ruan S.", "Zee N.", "Kabelo T.", "Priya G.", "Werner B.", "Ayanda F."]
const BOT_CITIES := ["Johannesburg", "Cape Town", "Durban", "Pretoria", "Bloemfontein", "Soweto", "Gqeberha", "Polokwane"]
const BOT_POSTS := [
	"Watched the audition rerun three times. That last note!", "Who is your early favourite this season? I cannot pick.", "Voting squads, check in. Phone bank opens after the show.", "That judge was harsh tonight. Honest, but harsh.", "My whole street is watching on one TV. The power went out twice.", "Prediction: the quiet one with the guitar takes it all.", "Rehearsal clip leaked and it sounds even better live.", "Please remember these are real people. Be kind in the comments.", "That duet gave me goosebumps. Harmony is back.", "Saving my votes for the finale. It is going to be close.",
]


static func empty_community() -> Dictionary:
	return {"posts": [], "scores": [], "own_posts": []}


static func ensure(state: GameState) -> Dictionary:
	if not (state.player.get("community", null) is Dictionary):
		state.player["community"] = empty_community()
	var c: Dictionary = state.player["community"]
	for k in empty_community().keys():
		if not (c.get(k, null) is Array):
			c[k] = []
	if not bool(state.flags.get("community_seeded", false)):
		flags_seed(state, c)
		state.flags["community_seeded"] = true
	return c


static func flags_seed(state: GameState, c: Dictionary) -> void:
	var rng := Util.rng(state.seed_value, "community", int(state.season.get("number", 1)))
	var ids := Util.pick_unique(rng, range(0, BOT_NAMES.size()), 6)
	for i in range(ids.size()):
		var bi := int(ids[i])
		c["posts"].append({
			"id": "bot_%d_%d" % [int(state.season.get("number", 1)), i], "author": String(BOT_NAMES[bi]), "city": String(Util.pick(rng, BOT_CITIES)),
			"text": String(BOT_POSTS[(bi + i) % BOT_POSTS.size()]), "day": state.day, "likes": rng.randi_range(8, 240), "is_player": false,
		})
	for i in range(ids.size()):
		var bi2 := int(ids[i])
		c["scores"].append({"name": String(BOT_NAMES[bi2]), "city": String(Util.pick(rng, BOT_CITIES)), "score": rng.randi_range(61, 94), "season": int(state.season.get("number", 1)), "is_player": false, "source": "local"})
	c["scores"].append({"name": String(state.player.name), "city": String(state.player.city), "score": int(round(float(state.player.get("best_score", 0.0)))), "season": int(state.season.get("number", 1)), "is_player": true, "source": "local"})


static func share_post(state: GameState, text: String) -> Dictionary:
	var clean := text.strip_edges()
	if clean.length() < 3 or clean.length() > 140:
		return {"ok": false, "msg": "Post must be 3 to 140 characters."}
	var c := ensure(state)
	var post := {"id": "me_%d_%d" % [state.day, c.own_posts.size() + 1], "author": String(state.player.name), "city": String(state.player.city), "text": clean, "day": state.day, "likes": 1, "is_player": true}
	c["posts"].push_front(post)
	c["own_posts"].push_front(String(post.id))
	while c["posts"].size() > 30:
		c["posts"].pop_back()
	state.add_feed_post("player", String(state.player.name), NPCFactory.handle_for(String(state.player.name)), clean, "post", 120 + int(state.player.fans) / 50, 10)
	return {"ok": true, "msg": "Posted to the community feed."}


static func record_score(state: GameState) -> void:
	var c := ensure(state)
	var best := int(round(float(state.player.get("best_score", 0.0))))
	var found := false
	for s in c.scores:
		if bool(s.get("is_player", false)):
			s["score"] = maxi(int(s.score), best)
			s["name"] = String(state.player.name)
			found = true
	if not found:
		c.scores.append({"name": String(state.player.name), "city": String(state.player.city), "score": best, "season": int(state.season.get("number", 1)), "is_player": true, "source": "local"})


static func tick(state: GameState) -> void:
	var c := ensure(state)
	var rng := Util.rng(state.seed_value, "community_tick", state.day * 23 + int(state.season.number))
	for p in c.posts:
		var gain := rng.randi_range(0, 9) + (int(state.player.fans) / 4000 if bool(p.get("is_player", false)) else 0)
		p["likes"] = int(p.get("likes", 0)) + gain
	record_score(state)
	# One new fictional post most days keeps the feed alive offline.
	if rng.randf() < 0.6:
		var bi := rng.randi_range(0, BOT_NAMES.size() - 1)
		c.posts.push_front({"id": "bot_%d_%d" % [state.day, bi], "author": String(BOT_NAMES[bi]), "city": String(Util.pick(rng, BOT_CITIES)), "text": String(Util.pick(rng, BOT_POSTS)), "day": state.day, "likes": rng.randi_range(0, 60), "is_player": false})
		while c.posts.size() > 30:
			c.posts.pop_back()


static func leaderboard(state: GameState) -> Array:
	var c := ensure(state)
	var rows: Array = []
	for s in c.scores:
		var row: Dictionary = s.duplicate(true)
		row["season"] = int(row.get("season", 1))
		row["score"] = int(row.get("score", 0))
		rows.append(row)
	rows.sort_custom(func(a, b): return int(a.score) > int(b.score) if int(a.score) != int(b.score) else String(a.name) < String(b.name))
	return rows


static func player_rank(state: GameState) -> int:
	var rows := leaderboard(state)
	for i in range(rows.size()):
		if bool(rows[i].get("is_player", false)):
			return i + 1
	return rows.size()


# ------------------------------------------------------------------ optional cloud sync

static func config() -> Dictionary:
	var db := GameDB.load_db()
	if not (db.get("meta", null) is Dictionary):
		db["meta"] = {}
	var cfg: Variant = db["meta"].get("sync", null)
	var out: Dictionary = SYNC_DEFAULT.duplicate(true)
	if cfg is Dictionary:
		for k in cfg.keys():
			out[k] = cfg[k]
				# Anon keys are stored in the on-device database only, never in a save file.
	return out


static func set_config(enabled: bool, url: String, key: String) -> Dictionary:
	var clean_url := url.strip_edges().trim_suffix("/")
	if enabled and (clean_url == "" or key.strip_edges() == ""):
		return {"ok": false, "msg": "Cloud sync needs your own backend URL and anon key. Sync stays off."}
	if clean_url != "" and not (clean_url.begins_with("https://") or clean_url.begins_with("http://")):
		return {"ok": false, "msg": "The backend URL must start with https://"}
	var db := GameDB.load_db()
	# Do not leave the key in the auto-generated schema: drop empty keys.
	if not (db.get("meta", null) is Dictionary):
		db["meta"] = {}
	var prev: Dictionary = config()
	var next: Dictionary = {"enabled": enabled, "url": clean_url, "key": key.strip_edges(), "last_sync": String(prev.get("last_sync", "")), "status": "ready" if enabled else "offline"}
	db["meta"]["sync"] = next
	GameDB.save_db(db)
	return {"ok": true, "msg": "Cloud sync on. Using %s." % clean_url if enabled else "Cloud sync off. The game works fully offline.", "config": next}


static func sync_enabled() -> bool:
	var cfg := config()
	return bool(cfg.get("enabled", false)) and String(cfg.get("url", "")) != "" and String(cfg.get("key", "")) != ""


static func sync_headers(cfg: Dictionary) -> Dictionary:
	var key := String(cfg.get("key", ""))
	return {"apikey": key, "Authorization": "Bearer " + key, "Content-Type": "application/json", "Prefer": "resolution=merge-duplicates"}


static func supabase_url(cfg: Dictionary, table: String) -> String:
	return String(cfg.get("url", "")) + "/rest/v1/" + table


static func note_sync(result_text: String) -> void:
	var db := GameDB.load_db()
	var cfg := config()
	cfg["last_sync"] = Time.get_datetime_string_from_system()
	cfg["status"] = result_text
	db["meta"]["sync"] = cfg
	GameDB.save_db(db)


static func remote_payload(state: GameState) -> Dictionary:
	# Small JSON body for the optional backend: top scores and recent posts.
	var rows := leaderboard(state).slice(0, 20)
	var scores: Array = []
	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		scores.append({"player_name": String(r.name), "city": String(r.get("city", "")), "score": int(r.score), "season": int(r.get("season", 1)), "row_id": "%d_%s" % [int(r.get("season", 1)), String(r.name).to_lower().replace(" ", "_")]})
	var posts: Array = []
	var feed: Array = ensure(state).posts.slice(0, 10)
	for i in range(feed.size()):
		var p: Dictionary = feed[i]
		posts.append({"post_id": String(p.id), "author": String(p.author), "city": String(p.get("city", "")), "text": String(p.text), "likes": int(p.get("likes", 0)), "day": int(p.day)})
	return {"scores": scores, "posts": posts}


static func merge_remote(state: GameState, remote: Dictionary) -> int:
	# Merge rows pulled from the backend into the local community. Returns the
	# number of new rows. Local data is never deleted; duplicates are skipped.
	var c := ensure(state)
	var added := 0
	var have_posts := {}
	for p in c.posts:
		have_posts[String(p.id)] = true
	for rp in remote.get("posts", []):
		if not (rp is Dictionary):
			continue
		var pid := String(rp.get("post_id", rp.get("id", "")))
		if pid == "" or have_posts.has(pid):
			continue
		have_posts[pid] = true
		c.posts.push_front({"id": pid, "author": String(rp.get("author", "Fan")), "city": String(rp.get("city", "")), "text": String(rp.get("text", "")), "day": int(rp.get("day", state.day)), "likes": int(rp.get("likes", 0)), "is_player": false})
		added += 1
	var have_scores := {}
	for s in c.scores:
		have_scores["%d|%s" % [int(s.get("season", 1)), String(s.get("name", "")).to_lower()]] = true
	for rs in remote.get("scores", []):
		if not (rs is Dictionary):
			continue
		var nm := String(rs.get("player_name", rs.get("name", "")))
		var season := int(rs.get("season", 1))
		if nm == "":
			continue
		var key := "%d|%s" % [season, nm.to_lower()]
		if have_scores.has(key):
			continue
		have_scores[key] = true
		c.scores.append({"name": nm, "city": String(rs.get("city", "")), "score": int(rs.get("score", 0)), "season": season, "is_player": nm.to_lower() == String(state.player.name).to_lower(), "source": "cloud"})
		added += 1
	while c.posts.size() > 40:
		c.posts.pop_back()
	return added
