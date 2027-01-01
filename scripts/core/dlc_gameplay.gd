class_name DLCGame
extends RefCounted

const TOUR_CITIES := [
	{"id": "jhb", "city": "Johannesburg", "country": "South Africa", "venue": "Ellis Park Arena", "capacity": 6500, "prestige": 2, "region": "GP", "intl": false},
	{"id": "cpt", "city": "Cape Town", "country": "South Africa", "venue": "Grand West Dome", "capacity": 5200, "prestige": 2, "region": "WC", "intl": false},
	{"id": "dbn", "city": "Durban", "country": "South Africa", "venue": "Moses Mabhida Hall", "capacity": 4800, "prestige": 2, "region": "KZN", "intl": false},
	{"id": "pta", "city": "Pretoria", "country": "South Africa", "venue": "Sun Arena", "capacity": 4000, "prestige": 1, "region": "GP", "intl": false},
	{"id": "bfn", "city": "Bloemfontein", "country": "South Africa", "venue": "Windmill Casino Theatre", "capacity": 2200, "prestige": 1, "region": "FS", "intl": false},
	{"id": "plk", "city": "Polokwane", "country": "South Africa", "venue": "Meropa Arena", "capacity": 2000, "prestige": 1, "region": "LP", "intl": false},
	{"id": "lon", "city": "London", "country": "United Kingdom", "venue": "O2 Indigo", "capacity": 2400, "prestige": 4, "region": "Other", "intl": true},
	{"id": "nyc", "city": "New York", "country": "USA", "venue": "Webster Hall", "capacity": 1500, "prestige": 5, "region": "Other", "intl": true},
	{"id": "atl", "city": "Atlanta", "country": "USA", "venue": "The Tabernacle", "capacity": 2600, "prestige": 4, "region": "Other", "intl": true},
	{"id": "lag", "city": "Lagos", "country": "Nigeria", "venue": "Eko Convention Centre", "capacity": 5000, "prestige": 4, "region": "Other", "intl": true},
	{"id": "nbo", "city": "Nairobi", "country": "Kenya", "venue": "KICC Dome", "capacity": 4200, "prestige": 3, "region": "Other", "intl": true},
	{"id": "tok", "city": "Tokyo", "country": "Japan", "venue": "Shibuya O-East", "capacity": 1400, "prestige": 5, "region": "Other", "intl": true},
]
const ROUTE_FEE := 4000
const TICKET_PRICE := {"ZA": 320, "intl": 950}

const OUTFITS := [
	{"id": "golden_armour", "name": "Golden Armour", "style": 0.4, "look": "Gold shoulder plates and warm light", "desc": "A winning-night look with gold shoulders and a long cape."},
	{"id": "velvet_royal", "name": "Velvet Royal", "style": 0.3, "look": "Deep purple velvet", "desc": "A soft velvet suit that reads rich on camera."},
	{"id": "kasi_fresh", "name": "Kasi Fresh", "style": 0.25, "look": "Print shirt, clean sneakers", "desc": "Bold local print and a crisp silhouette."},
	{"id": "midnight_suit", "name": "Midnight Suit", "style": 0.35, "look": "Black suit, silver thread", "desc": "Sharp tailoring for a stripped-back ballad."},
	{"id": "stage_royalty", "name": "Stage Royalty", "style": 0.5, "look": "Crown motif and mirrored jacket", "desc": "The full star look for a live show. Reflective panels catch every light."},
	{"id": "sunset_silk", "name": "Sunset Silk", "style": 0.3, "look": "Orange silk and gold hoops", "desc": "Warm colours that glow under stage lights."},
]
const STAGE_LOOKS := ["Studio clean", "Golden hour", "Neon night", "Crown lights", "Stadium haze"]

const STUDIO_GENRES := ["Pop", "Afro-Pop", "Amapiano", "Gospel", "Soul", "R&B", "Rock", "Dance"]
const STUDIO_MOODS := ["Tender", "Joyful", "Brooding", "Upbeat", "Yearning", "Confident"]
const STRUCTURES := [
	{"id": "hook", "label": "Hook first", "q": 6, "desc": "Chorus in the first twenty seconds. Radio friendly."},
	{"id": "anthem", "label": "Slow-build anthem", "q": 7, "desc": "Quiet verse, huge final chorus."},
	{"id": "story", "label": "Story song", "q": 9, "desc": "A whole life in three verses. Critics love it."},
	{"id": "dance", "label": "Dance-floor engine", "q": 5, "desc": "Log drums, a drop and a chant."},
]
const HOOKS := [
	{"id": "sing_it_back", "label": "\"Sing it back to me\"", "q": 6},
	{"id": "one_more_night", "label": "\"One more night\"", "q": 5},
	{"id": "watch_me_rise", "label": "\"Watch me rise\"", "q": 8},
	{"id": "home_in_my_chest", "label": "\"Home is in my chest\"", "q": 9},
]
const PROD_STEPS := ["Demo", "Arrangement", "Mix", "Master"]
const WRITE_COST := 1200
const PROD_COST := 400

const REWARD_SONGS := {
	"dlc_golden_hour": {"id": "dlc_golden_hour", "title": "Golden Hour", "credit": "Original (Rewards Pack)", "genre": "Afro-Pop", "mood": "Joyful", "diff": 3, "bpm": 104, "low": 55, "high": 74, "duration": 92.0},
	"dlc_glass_city": {"id": "dlc_glass_city", "title": "Glass City", "credit": "Original (Rewards Pack)", "genre": "Pop", "mood": "Brooding", "diff": 4, "bpm": 88, "low": 53, "high": 73, "duration": 96.0},
	"dlc_home_fire": {"id": "dlc_home_fire", "title": "Home Fire", "credit": "Original (Rewards Pack)", "genre": "Soul", "mood": "Tender", "diff": 3, "bpm": 76, "low": 52, "high": 69, "duration": 98.0},
	"dlc_log_drum_heart": {"id": "dlc_log_drum_heart", "title": "Log Drum Heart", "credit": "Original (Rewards Pack)", "genre": "Amapiano", "mood": "Upbeat", "diff": 3, "bpm": 112, "low": 54, "high": 72, "duration": 88.0},
	"dlc_sunday_crown": {"id": "dlc_sunday_crown", "title": "Sunday Crown", "credit": "Original (Rewards Pack)", "genre": "Gospel", "mood": "Joyful", "diff": 4, "bpm": 84, "low": 57, "high": 76, "duration": 100.0},
	"dlc_runway_echo": {"id": "dlc_runway_echo", "title": "Runway Echo", "credit": "Original (Rewards Pack)", "genre": "Dance", "mood": "Confident", "diff": 4, "bpm": 120, "low": 55, "high": 73, "duration": 86.0},
}

static func _fail(msg: String) -> Dictionary:
	return {"ok": false, "msg": msg}

static func ensure(state: GameState) -> void:
	var p: Dictionary = state.player
	for k in ["studio_songs", "charts", "outfits"]:
		if not (p.get(k, null) is Array):
			p[k] = []
	if not (p.get("world_tour", null) is Dictionary):
		p["world_tour"] = {}
	if not (p.get("outfit", null) is String):
		p["outfit"] = ""
	if not (p.get("stage_look", null) is String):
		p["stage_look"] = "Studio clean"

static func reward_song(song_id: String) -> Dictionary:
	if DLC.owns("rewards") and REWARD_SONGS.has(song_id):
		return REWARD_SONGS[song_id]
	return {}

static func reward_song_ids() -> Array:
	return REWARD_SONGS.keys()

static func outfit_for(outfit_id: String) -> Dictionary:
	for o in OUTFITS:
		if String(o.id) == outfit_id:
			return o
	return {}

static func equip_outfit(state: GameState, outfit_id: String) -> Dictionary:
	if not DLC.owns("rewards"):
		return _fail("The Rewards Pack is not unlocked.")
	ensure(state)
	if outfit_for(outfit_id).is_empty():
		return _fail("Unknown outfit.")
	state.player["outfit"] = outfit_id
	var o := outfit_for(outfit_id)
	state.player["stage_look"] = String(o.look)
	return {"ok": true, "msg": "Outfit equipped: %s. Stage look: %s." % [String(o.name), String(o.look)]}

static func style_bonus(state: GameState) -> float:
	if not DLC.owns("rewards"):
		return 0.0
	ensure(state)
	var o := outfit_for(String(state.player.get("outfit", "")))
	return float(o.get("style", 0.0)) if not o.is_empty() else 0.0

static func city(city_id: String) -> Dictionary:
	for c in TOUR_CITIES:
		if String(c.id) == city_id:
			return c
	return {}

static func tour_status(state: GameState) -> Dictionary:
	ensure(state)
	var wt: Dictionary = state.player.get("world_tour", {})
	return wt

static func book_route(state: GameState, city_ids: Array) -> Dictionary:
	if not DLC.owns("world_tour"):
		return _fail("The World Tour Pack is not unlocked.")
	ensure(state)
	var wt: Dictionary = state.player.get("world_tour", {})
	if not wt.is_empty() and int(wt.get("index", 0)) < wt.get("route", []).size():
		return _fail("A tour is already running. Finish it first.")
	var clean: Array = []
	for cid in city_ids:
		if city(String(cid)).is_empty():
			return _fail("Unknown tour city.")
		if not (String(cid) in clean):
			clean.append(String(cid))
	if clean.is_empty() or clean.size() > 8:
		return _fail("Pick between 1 and 8 cities for a route.")
	if int(state.player.money) < ROUTE_FEE:
		return _fail("A tour route costs %s in deposits. You have %s." % [Util.money(ROUTE_FEE), Util.money(int(state.player.money))])
	state.add_money(-ROUTE_FEE, "World tour deposit")
	state.player["world_tour"] = {"route": clean, "index": 0, "active": true, "results": [], "started_day": state.day, "started_season": int(state.season.number)}
	state.log_career("World tour booked: %d cities." % clean.size())
	return {"ok": true, "msg": "Tour booked: %d cities. One city plays each day. First stop tomorrow." % clean.size()}

static func _play_city(state: GameState, wt: Dictionary, cid: String) -> Dictionary:
	var c := city(cid)
	var p: Dictionary = state.player
	var is_intl := bool(c.intl)
	var fans := int(p.get("fans", 0))
	var rep := int(p.get("reputation", 0))
	var same_region := String(p.get("region", "")) == String(c.region)
	var need := float(c.capacity) * (1.6 if is_intl else 0.9)
	var reach := clampf(float(fans) / maxf(1.0, need) + float(rep) * 0.004 + (0.12 if same_region else 0.0) + float(c.prestige) * 0.03 - (0.08 if is_intl else 0.0), 0.15, 1.0)
	var attendance := int(float(c.capacity) * reach)
	var price := int(TICKET_PRICE["intl"] if is_intl else TICKET_PRICE["ZA"])
	var revenue := attendance * price
	var cost := int(float(c.capacity) * (45.0 if is_intl else 22.0)) + (ROUTE_FEE / 4 if is_intl else 0)
	var profit := revenue - cost
	var fan_gain := int(float(attendance) * (0.35 if is_intl else 0.55)) + int(c.prestige) * 60
	state.add_money(revenue, "Tour tickets: %s" % String(c.city))
	state.add_money(-cost, "Tour costs: %s" % String(c.city))
	state.change_stat("energy", -12.0)
	state.change_stat("burnout", 4.0)
	state.add_fans(fan_gain)
	state.add_rep(2 if profit > 0 else -1)
	state.add_like(1 if reach > 0.6 else 0)
	var res := {"city": c.city, "country": c.country, "venue": c.venue, "attendance": attendance, "revenue": revenue, "cost": cost, "profit": profit, "fans_gain": fan_gain, "sold_out": reach >= 0.98, "day": state.day}
	state.log_career("World tour %s, %s: %d in %s, profit %s." % [String(c.city), String(c.country), attendance, String(c.venue), Util.money(profit)])
	state.player.tours.push_front({"tier": 9, "key": "World tour: %s" % String(c.city), "attendance": attendance, "revenue": revenue, "cost": cost, "profit": profit, "fans_gain": fan_gain, "day": state.day, "season": int(state.season.number)})
	if profit > 0:
		state.add_news("%s plays %s in %s. %d through the doors." % [String(p.name), String(c.venue), String(c.city), attendance], "tour")
	return res

static func world_tour_tick(state: GameState) -> void:
	if not DLC.owns("world_tour"):
		return
	ensure(state)
	var wt: Dictionary = state.player.get("world_tour", {})
	if wt.is_empty() or not bool(wt.get("active", false)):
		return
	var route: Array = wt.get("route", [])
	var idx := int(wt.get("index", 0))
	if idx >= route.size():
		wt["active"] = false
		return
	var cid := String(route[idx])
	if city(cid).is_empty():
		wt["active"] = false
		return
	if float(state.player.get("energy", 0.0)) < 8.0:
		wt.results.append({"city": String(state.npcs[cid].name) if state.npcs.has(cid) else cid, "skipped": true, "day": state.day})
		wt["index"] = idx + 1
		state.add_headline("%s cancels a tour stop, citing exhaustion." % String(state.player.name), "health")
		return
	var res := _play_city(state, wt, cid)
	wt.results.append(res)
	wt["index"] = idx + 1
	if int(wt.index) >= route.size():
		wt["active"] = false
	state.player["world_tour"] = wt

static func write_song(state: GameState, title: String, genre: String, mood: String, structure_id: String, hook_id: String) -> Dictionary:
	if not DLC.owns("producer_songwriter"):
		return _fail("The Producer & Songwriter Pack is not unlocked.")
	ensure(state)
	var clean := title.strip_edges()
	if clean.length() < 2 or clean.length() > 30:
		return _fail("Song title must be 2 to 30 characters.")
	if not (genre in STUDIO_GENRES) or not (mood in STUDIO_MOODS):
		return _fail("Pick a genre and a mood.")
	var structure := {}
	for s in STRUCTURES:
		if String(s.id) == structure_id:
			structure = s
	if structure.is_empty():
		return _fail("Pick a song structure.")
	var hook := {}
	for h in HOOKS:
		if String(h.id) == hook_id:
			hook = h
	if hook.is_empty():
		return _fail("Pick a hook.")
	if int(state.daily.get("ap", 0)) < 1:
		return _fail("No actions left today. End the day.")
	if int(state.player.money) < WRITE_COST:
		return _fail("Studio time costs %s. You do not have enough." % Util.money(WRITE_COST))
	state.spend_ap(1)
	state.add_money(-WRITE_COST, "Studio writing session")
	state.change_stat("energy", -10.0)
	var rng := Util.rng(state.seed_value, "write_" + clean, state.day * 3 + int(state.season.number))
	var prof := float(int(state.player.genre_prof.get(genre, 12))) / 100.0
	var q := 30.0 + float(structure.q) * 2.0 + float(hook.q) * 1.5 + prof * 18.0 + float(state.player.stats.charisma) * 0.12 + rng.randf_range(-4.0, 4.0)
	q = clampf(q, 10.0, 75.0)
	var song := {"id": "u_%d" % (int(state.player.studio_songs.size()) + 1), "title": clean, "genre": genre, "mood": mood, "structure": String(structure.label), "hook": String(hook.label), "quality": snappedf(q, 0.1), "step": 0, "ready": false, "released_day": -1, "streams": 0, "royalties": 0, "peak": 0}
	state.player.studio_songs.append(song)
	state.log_career("Wrote '%s' (%s, %s). Quality seed %.0f." % [clean, genre, mood, q])
	return {"ok": true, "msg": "'%s' written. Raw quality %.0f/100. Produce it step by step to finish it." % [clean, q], "index": state.player.studio_songs.size() - 1}

static func produce(state: GameState, song_index: int) -> Dictionary:
	if not DLC.owns("producer_songwriter"):
		return _fail("The Producer & Songwriter Pack is not unlocked.")
	ensure(state)
	var songs: Array = state.player.studio_songs
	if song_index < 0 or song_index >= songs.size():
		return _fail("Song not found.")
	var song: Dictionary = songs[song_index]
	if bool(song.ready):
		return _fail("That song is already mastered.")
	if int(state.daily.get("ap", 0)) < 1:
		return _fail("No actions left today. End the day.")
	if int(state.player.money) < PROD_COST:
		return _fail("A studio session costs %s. You do not have enough." % Util.money(PROD_COST))
	state.spend_ap(1)
	state.add_money(-PROD_COST, "Studio production: %s" % String(song.title))
	state.change_stat("energy", -8.0)
	var rng := Util.rng(state.seed_value, "produce_%s" % String(song.id), state.day * 7 + int(song.step))
	var step := int(song.step)
	var gain: float = float([5.0, 7.0, 6.0, 8.0][step]) + rng.randf_range(-1.5, 2.5)
	if float(state.player.stats.vocal) >= 70.0:
		gain += 1.0
	song["quality"] = clampf(float(song.quality) + gain, 10.0, 100.0)
	song["step"] = step + 1
	var done := int(song.step) >= PROD_STEPS.size()
	if done:
		song["ready"] = true
		state.player["genre_prof"][String(song.genre)] = mini(100, int(state.player.genre_prof.get(String(song.genre), 12)) + 4)
		state.log_career("Finished producing '%s' (quality %.0f)." % [String(song.title), float(song.quality)])
		return {"ok": true, "msg": "'%s' is mastered. Final quality %.0f/100. Release it from the Studio screen." % [String(song.title), float(song.quality)], "done": true, "quality": float(song.quality)}
	return {"ok": true, "msg": "%s done for '%s'. Quality now %.0f/100." % [String(PROD_STEPS[step]), String(song.title), float(song.quality)], "done": false, "quality": float(song.quality)}

static func release_song(state: GameState, song_index: int) -> Dictionary:
	if not DLC.owns("producer_songwriter"):
		return _fail("The Producer & Songwriter Pack is not unlocked.")
	ensure(state)
	var songs: Array = state.player.studio_songs
	if song_index < 0 or song_index >= songs.size():
		return _fail("Song not found.")
	var song: Dictionary = songs[song_index]
	if not bool(song.ready):
		return _fail("Finish producing the song before release.")
	if int(song.get("released_day", -1)) >= 0:
		return _fail("That song is already released.")
	var rng := Util.rng(state.seed_value, "release_%s" % String(song.id), state.day + int(state.season.number) * 11)
	var reach := clampf(float(state.player.fans) / 4000.0, 0.1, 1.5)
	var quality := float(song.quality)
	var pos := clampi(int(round(21.0 - quality * 0.16 - reach * 3.0 + rng.randf_range(-2.0, 2.0))), 1, 40)
	if quality >= 85.0 and reach >= 0.5:
		pos = mini(pos, 3)
	song["released_day"] = state.day
	song["peak"] = pos
	song["last_pos"] = pos
	_chart_enter(state, song, pos)
	var fans_gain := int((quality * 8.0 + reach * 400.0) * rng.randf_range(0.8, 1.25))
	state.add_fans(fans_gain)
	state.add_rep(2 if pos <= 10 else 1)
	state.add_feed_post("player", String(state.player.name), NPCFactory.handle_for(String(state.player.name)), "'%s' is out now. I wrote this one myself. %s" % [String(song.title), String(song.hook)], "release", 800 + fans_gain, 90 + fans_gain / 8)
	state.log_career("Released '%s'. Chart peak #%d. +%d fans." % [String(song.title), pos, fans_gain])
	return {"ok": true, "msg": "'%s' released. It enters the chart at #%d. +%d fans." % [String(song.title), pos, fans_gain], "position": pos}

static func _chart_week(state: GameState) -> int:
	return int((state.day - 1) / 7)

static func studio_tick(state: GameState) -> void:
	if not DLC.owns("producer_songwriter"):
		return
	ensure(state)
	var rng := Util.rng(state.seed_value, "studio_tick", state.day * 19 + int(state.season.number))
	var per_stream := 0.012
	var fc_mult := 1.0
	if String(DayEvents.fanclub(state).get("perk", "")) == "streams":
		fc_mult = 1.15
	for song in state.player.studio_songs:
		if int(song.get("released_day", -1)) < 0:
			continue
		var age := state.day - int(song.released_day)
		var weekly_streams := int(float(state.player.fans) * (float(song.quality) / 100.0) * 0.12 * maxf(0.15, 1.0 - float(age) / 90.0) * rng.randf_range(0.85, 1.2))
		song["streams"] = int(song.get("streams", 0)) + weekly_streams
		if state.day % 7 == 0 and weekly_streams > 0:
			var roy := int(float(weekly_streams) * per_stream * fc_mult)
			song["royalties"] = int(song.get("royalties", 0)) + roy
			if roy > 0:
				state.add_money(roy, "Royalties: %s" % String(song.title))
		if int(song.get("peak", 40)) > 1 and rng.randf() < 0.35:
			song["peak"] = int(song.peak) - 1
	_chart_update(state)

static func chart(state: GameState) -> Array:
	ensure(state)
	return state.player.get("charts", [])

static func _chart_enter(state: GameState, song: Dictionary, pos: int) -> void:
	var charts: Array = state.player.get("charts", [])
	var artist := String(state.player.name)
	charts = charts.filter(func(e): return not (bool(e.get("is_player", false)) and String(e.get("title", "")) == String(song.title)))
	charts.append({"title": String(song.title), "artist": artist, "pos": pos, "peak": pos, "is_player": true, "week": _chart_week(state)})
	if pos <= 40:
		charts.append({"title": "Midnight Radio", "artist": "Khanya", "pos": mini(40, pos + 1), "peak": pos + 1, "is_player": false, "week": _chart_week(state)})
	state.player["charts"] = _trim_chart(charts)

static func _trim_chart(charts: Array) -> Array:
	charts.sort_custom(func(a, b): return int(a.get("pos", 99)) < int(b.get("pos", 99)))
	while charts.size() > 24:
		charts.pop_back()
	return charts

static func _chart_update(state: GameState) -> void:
	var charts: Array = state.player.get("charts", [])
	if charts.is_empty():
		var rng0 := Util.rng(state.seed_value, "chart_seed", int(state.season.number))
		var titles := ["Midnight Radio", "Kasi Lights", "Sunday Morning", "Paper Crown", "Slow Thunder", "Abantu", "Neon Dust"]
		for i in range(titles.size()):
			charts.append({"title": String(titles[i]), "artist": String(Util.pick(rng0, WorldData.FIRST_NAMES)) + " " + String(Util.pick(rng0, WorldData.LAST_NAMES)), "pos": i + 1, "peak": i + 1, "is_player": false, "week": _chart_week(state)})
	var rng := Util.rng(state.seed_value, "chart_move", _chart_week(state) * 17 + int(state.season.number))
	for e in charts:
		var move := rng.randi_range(-2, 2)
		if bool(e.get("is_player", false)):
			move = rng.randi_range(-3, 1)
			e["peak"] = mini(int(e.get("peak", 40)), int(e.get("pos", 40)))
		e["pos"] = clampi(int(e.get("pos", 20)) + move, 1, 40)
		e["week"] = _chart_week(state)
	charts.sort_custom(func(a, b): return int(a.get("pos", 99)) < int(b.get("pos", 99)))
	var used := {}
	for e in charts:
		var p := int(e.get("pos", 1))
		while used.has(p):
			p += 1
		used[p] = true
		e["pos"] = p
	state.player["charts"] = _trim_chart(charts)

static func start_duet_season(state: GameState, partner_id: String = "") -> Dictionary:
	if not DLC.owns("duets_groups"):
		return _fail("The Duets & Groups Pack is not unlocked.")
	var partner := partner_id
	if partner == "" or not state.npcs.has(partner) or not (partner in state.season.get("active", [])):
		var best: Dictionary = {}
		for id in state.season.get("active", []):
			if not state.npcs.has(id):
				continue
			var npc: Dictionary = state.npcs[id]
			if best.is_empty() or float(npc.stats.get("vocal", 50)) + Relationships.score(state, String(id)) * 0.1 > float(best.stats.get("vocal", 50)) + Relationships.score(state, String(best.id)) * 0.1:
				best = npc
		if best.is_empty():
			return _fail("No partner is available yet.")
		partner = String(best.id)
	if not (partner in state.season.get("active", [])):
		return _fail("That contestant is not active this season.")
	var npc: Dictionary = state.npcs[partner]
	state.season["season_type"] = "duets"
	state.season["duet_partner_id"] = partner
	state.season["duet_partner_name"] = String(npc.name)
	state.season["group_name"] = "%s & %s" % [String(state.player.name), String(npc.name)]
	state.add_headline("%s and %s enter the season as a duo: %s." % [String(state.player.name), String(npc.name), String(state.season.group_name)], "season")
	return {"ok": true, "msg": "Duets & Groups season: %s. Your partner is %s. Pair performances add a bonus based on their voice and your relationship." % [String(state.season.group_name), String(npc.name)]}

static func partner_bonus(state: GameState, event: Dictionary) -> Array:
	if not DLC.owns("duets_groups") or String(state.season.get("season_type", "")) != "duets":
		return [0.0, ""]
	var pid := String(state.season.get("duet_partner_id", ""))
	if pid == "" or not state.npcs.has(pid) or not (pid in state.season.get("active", [])):
		return [-0.5, "Duet partner is out of the competition."]
	var npc: Dictionary = state.npcs[pid]
	var rel := Relationships.score(state, pid)
	var kind := String(event.get("kind", ""))
	var bonus := 0.6 + float(npc.stats.get("vocal", 50)) * 0.012 + clampf(float(rel) / 60.0, -0.8, 0.8)
	if kind in ["live", "finale_theme", "finale", "group"]:
		bonus += 0.4
	if rel < -20:
		bonus -= 0.8
	return [snappedf(clampf(bonus, -1.5, 2.5), 0.01), "Duet partner %s: %s (relationship %d)." % [String(npc.name), ("+%s" % str(snappedf(clampf(bonus, -1.5, 2.5), 0.01))) if bonus >= 0.0 else str(snappedf(clampf(bonus, -1.5, 2.5), 0.01)), rel]]

static func duet_tick(state: GameState) -> void:
	if String(state.season.get("season_type", "")) != "duets":
		return
	var pid := String(state.season.get("duet_partner_id", ""))
	if pid == "":
		return
	if not state.npcs.has(pid) or not (pid in state.season.get("active", [])):
		state.add_headline("The duo %s is over: %s is out of the competition." % [String(state.season.get("group_name", "")), String(state.npcs.get(pid, {}).get("name", "your partner"))], "elimination")
		state.season["duet_partner_id"] = ""
		return
	var rng := Util.rng(state.seed_value, "duet_tick", state.day)
	if rng.randf() < 0.25 and Relationships.score(state, pid) < 20:
		Relationships.adjust(state, pid, 2, "Rehearsed our duet together")

static func init_judge_rivalry(state: GameState) -> void:
	if not DLC.owns("judges_feuds"):
		return
	if state.season.get("judge_rivalry", null) is Dictionary:
		return
	var points := {}
	for jid in state.season.get("judges", []):
		points[String(jid)] = 0
	state.season["judge_rivalry"] = {"points": points, "events": [], "week": -1, "leader": ""}
	state.add_headline("Judges' rivalry: this season's panel has history, and the gloves are off.", "feud")

static func rivalry_scores(state: GameState) -> Array:
	var jr: Dictionary = state.season.get("judge_rivalry", {})
	var points: Dictionary = jr.get("points", {})
	var out: Array = []
	for jid in points.keys():
		if state.npcs.has(jid):
			out.append({"judge_id": String(jid), "name": String(state.npcs[jid].name), "points": int(points[jid]), "title": String(state.npcs[jid].get("archetype", "Judge"))})
	out.sort_custom(func(a, b): return int(a.points) > int(b.points) if int(a.points) != int(b.points) else String(a.name) < String(b.name))
	return out

static func judge_rivalry_tick(state: GameState) -> void:
	if not DLC.owns("judges_feuds"):
		return
	init_judge_rivalry(state)
	var jr: Dictionary = state.season.get("judge_rivalry", {})
	var week := DayEvents.week_of(state)
	if int(jr.get("week", -1)) == week or state.day % 7 != 0:
		return
	jr["week"] = week
	var rng := Util.rng(state.seed_value, "judge_rivalry", week * 31 + int(state.season.number))
	var points: Dictionary = jr.get("points", {})
	for jid in points.keys():
		var judge: Dictionary = state.npcs.get(String(jid), {})
		if judge.is_empty():
			continue
		var add := int(rng.randi_range(1, 3)) + clampi(int(Relationships.score(state, String(jid))) / 25, -1, 2)
		for cid in state.season.get("active", []):
			if bool(judge.get("favorites", {}).get(cid, false)):
				add += 2
				break
		points[jid] = int(points[jid]) + maxi(0, add)
	jr["points"] = points
	var table := rivalry_scores(state)
	if table.size() >= 2:
		jr["leader"] = String(table[0].judge_id)
		var line := "Judges' table: %s leads on %d points, with %s close behind." % [String(table[0].name), int(table[0].points), String(table[1].name)]
		jr.events.append({"week": week, "text": line})
		while jr.events.size() > 12:
			jr.events.pop_front()
		state.add_headline(line, "feud")
		if rng.randf() < 0.5:
			state.add_feed_post(String(table[0].judge_id), String(table[0].name), String(state.npcs[table[0].judge_id].handle), "%s says the panel is not a democracy. %s" % [String(table[0].name), ("I am winning it anyway." if rng.randf() < 0.5 else "Some of my colleagues should take notes.")], "judge", 500 + rng.randi_range(0, 700), 90 + rng.randi_range(0, 80))

static func on_season_start(state: GameState) -> void:
	ensure(state)
	if DLC.owns("judges_feuds"):
		init_judge_rivalry(state)
	if DLC.owns("rewards"):
		var ids: Array = state.season.get("song_ids", [])
		for sid in REWARD_SONGS.keys():
			if not (sid in ids):
				ids.append(sid)
		state.season["song_ids"] = ids
		state.season["reward_songs"] = REWARD_SONGS.keys()
	if DLC.owns("duets_groups"):
		state.season["duets_available"] = true
		if String(state.player.get("next_season_type", "")) == "duets":
			state.player["next_season_type"] = ""
			start_duet_season(state)
		elif String(state.season.get("season_type", "")) != "duets":
			state.season["season_type"] = "solo"

static func on_player_perf(state: GameState, event: Dictionary, perf: Dictionary, song: Dictionary) -> Dictionary:
	if perf.is_empty():
		return {}
	var ev_kind := String(event.get("kind", ""))
	var is_singoff := bool(perf.get("singoff", false))
	var notes: Array = []
	var bonus := 0.0
	if not is_singoff and ev_kind not in ["results"]:
		var d := partner_bonus(state, event)
		bonus += float(d[0])
		if String(d[1]) != "":
			notes.append(String(d[1]))
		if DLC.owns("judges_feuds"):
			var jr: Dictionary = state.season.get("judge_rivalry", {})
			var leader := String(jr.get("leader", ""))
			if leader != "" and state.npcs.has(leader) and Relationships.score(state, leader) >= 10:
				bonus += 0.5
				notes.append("Judges' rivalry: %s is in your corner. +0.5." % String(state.npcs[leader].name))
	if not is_singoff and absf(bonus) > 0.0:
		perf["total"] = clampf(float(perf.get("total", 50.0)) + bonus, 0.0, 100.0)
		perf["dlc_bonus"] = snappedf(bonus, 0.01)
		perf["dlc_notes"] = notes
	return {"bonus": snappedf(bonus, 0.01), "notes": notes}

static func tick(state: GameState) -> void:
	ensure(state)
	world_tour_tick(state)
	studio_tick(state)
	duet_tick(state)
	judge_rivalry_tick(state)
