class_name WorldSim
extends RefCounted
## The industry calendar. Each day NPCs post, release music, sign deals, date,
## feud, trend or flop, while judges and the host react to the player and the cast.


static func tick(state: GameState, skipped: bool = false) -> void:
	var rng := Util.rng(state.seed_value, "world_tick", state.day * 1009 + int(state.season.number) * 97 + (1 if skipped else 0))
	_active_posts(state, rng, skipped)
	_alumni_events(state, rng)
	_judge_and_host_posts(state, rng)
	_scandal_gossip(state, rng)


static func _active_posts(state: GameState, rng: RandomNumberGenerator, skipped: bool) -> void:
	var active: Array = state.season.get("active", [])
	if active.is_empty():
		return
	var count := mini(1 if skipped else 2, active.size())
	var picks := Util.pick_unique(rng, active, count)
	for cid in picks:
		if not state.npcs.has(cid):
			continue
		var npc: Dictionary = state.npcs[cid]
		var kinds := ["rehearsal", "nerves", "hype", "gratitude", "shade", "feud", "throwback"]
		var weights := [0.30, 0.14, 0.20, 0.18, 0.08, 0.06, 0.04]
		var kind: String = kinds[Util.weighted_index(rng, weights)]
		var text: String = String(Util.pick(rng, StoryData.FEED_POSTS[kind]))
		if kind in ["shade", "feud"] and String(state.player.get("rival_id", "")) == cid:
			NPCMemory.record(state, cid, "shaded_me", "Took a public swipe at me on the feed.", -1)
		var likes := 60 + int(float(npc.get("fans", 0)) * 0.10) + rng.randi_range(0, 320)
		state.add_feed_post(cid, npc.name, npc.handle, text, kind, likes, maxi(1, likes / 14 + rng.randi_range(0, 18)))
		if kind == "feud":
			state.add_headline(StoryData.HEADLINE_TEMPLATES["feud"].format({"a": npc.name, "b": state.player.name if String(state.player.get("rival_id", "")) == cid else "the rest of the cast"}), "feud")
		npc["likeability"] = clampi(int(npc.likeability) + (1 if kind in ["gratitude", "hype"] else 0), 0, 100)


static func _alumni_events(state: GameState, rng: RandomNumberGenerator) -> void:
	var active: Array = state.season.get("active", [])
	var alumni: Array = []
	for id in state.npcs.keys():
		var npc: Dictionary = state.npcs[id]
		if npc.get("role", "") == "contestant" and not (id in active):
			alumni.append(id)
	if alumni.is_empty():
		return
	var count := mini(2, alumni.size())
	var picks := Util.pick_unique(rng, alumni, count)
	for cid in picks:
		if not state.npcs.has(cid):
			continue
		var npc: Dictionary = state.npcs[cid]
		var roll := rng.randf()
		if roll < 0.34:
			_release_single(state, npc, rng)
		elif roll < 0.46:
			_signing(state, npc, rng)
		elif roll < 0.60:
			_dating(state, npc, rng)
		elif roll < 0.76:
			_feud(state, npc, rng)
		elif roll < 0.92:
			_throwback(state, npc, rng)
		else:
			_flop(state, npc, rng)


static func _release_single(state: GameState, npc: Dictionary, rng: RandomNumberGenerator) -> void:
	var pool: Array = []
	for s in SongLibrary.ALL:
		if s.id != "coronation":
			pool.append(s)
	var song: Dictionary = Util.pick(rng, pool)
	npc["last_song"] = song.title
	var trend_chance := clampf(0.28 + float(npc.get("stats", {}).get("charisma", 50)) * 0.004 + float(npc.get("fans", 0)) / 60000.0, 0.15, 0.82)
	if rng.randf() < trend_chance:
		var gain := rng.randi_range(120, 900) + int(float(npc.get("fans", 0)) * 0.04)
		npc["fans"] = int(npc.get("fans", 0)) + gain
		state.add_feed_post(npc.id, npc.name, npc.handle, String(Util.pick(rng, StoryData.FEED_POSTS["release"])), "release", 300 + gain, 40 + gain / 12)
		state.add_headline(StoryData.HEADLINE_TEMPLATES["trend"].format({"a": npc.name, "song": song.title}), "trend")
		npc["last_release_result"] = "trend"
	else:
		npc["fans"] = int(npc.get("fans", 0)) + rng.randi_range(5, 60)
		state.add_feed_post(npc.id, npc.name, npc.handle, String(Util.pick(rng, StoryData.FEED_POSTS["flop"])), "flop", 90 + rng.randi_range(0, 180), 12)
		state.add_headline(StoryData.HEADLINE_TEMPLATES["flop"].format({"a": npc.name, "song": song.title}), "flop")
		npc["last_release_result"] = "flop"


static func _signing(state: GameState, npc: Dictionary, rng: RandomNumberGenerator) -> void:
	var label: String = String(Util.pick(rng, PeopleData.LABELS))
	npc["status"] = "signed"
	npc["label"] = label
	npc["fans"] = int(npc.get("fans", 0)) + rng.randi_range(150, 700)
	state.add_feed_post(npc.id, npc.name, npc.handle, String(Util.pick(rng, StoryData.FEED_POSTS["signing"])), "signing", 700 + rng.randi_range(0, 900), 90)
	state.add_headline(StoryData.HEADLINE_TEMPLATES["signing"].format({"a": npc.name, "label": label}), "signing")


static func _dating(state: GameState, npc: Dictionary, rng: RandomNumberGenerator) -> void:
	var options: Array = []
	for id in state.npcs.keys():
		if id != npc.id and state.npcs[id].get("role", "") == "contestant":
			options.append(id)
	if options.is_empty():
		return
	var other_id: String = String(Util.pick(rng, options))
	var other: Dictionary = state.npcs[other_id]
	if String(npc.get("partner_id", "")) == "" and String(other.get("partner_id", "")) == "":
		npc["partner_id"] = other_id
		other["partner_id"] = npc.id
		state.add_feed_post(npc.id, npc.name, npc.handle, String(Util.pick(rng, StoryData.FEED_POSTS["dating"])), "dating", 900 + rng.randi_range(0, 1100), 140 + rng.randi_range(0, 90))
		state.add_headline(StoryData.HEADLINE_TEMPLATES["dating"].format({"a": npc.name, "b": other.name}), "dating")
	elif String(npc.get("partner_id", "")) != "":
		state.add_feed_post(npc.id, npc.name, npc.handle, String(Util.pick(rng, StoryData.FEED_POSTS["dating"])), "dating", 400 + rng.randi_range(0, 500), 60)


static func _feud(state: GameState, npc: Dictionary, rng: RandomNumberGenerator) -> void:
	var options: Array = []
	for id in state.npcs.keys():
		if id != npc.id and state.npcs[id].get("role", "") == "contestant":
			options.append(id)
	if options.is_empty():
		return
	var other_id: String = String(Util.pick(rng, options))
	var other: Dictionary = state.npcs[other_id]
	if not (other_id in npc.get("rival_ids", [])):
		npc.rival_ids.append(other_id)
	if not (npc.id in other.get("rival_ids", [])):
		other.rival_ids.append(npc.id)
	state.add_feed_post(npc.id, npc.name, npc.handle, String(Util.pick(rng, StoryData.FEED_POSTS["shade"])), "feud", 500 + rng.randi_range(0, 700), 90 + rng.randi_range(0, 80))
	state.add_headline(StoryData.HEADLINE_TEMPLATES["feud"].format({"a": npc.name, "b": other.name}), "feud")


static func _throwback(state: GameState, npc: Dictionary, rng: RandomNumberGenerator) -> void:
	state.add_feed_post(npc.id, npc.name, npc.handle, String(Util.pick(rng, StoryData.FEED_POSTS["throwback"])), "throwback", 200 + rng.randi_range(0, 500), 24)


static func _flop(state: GameState, npc: Dictionary, rng: RandomNumberGenerator) -> void:
	var song: Dictionary = Util.pick(rng, SongLibrary.ALL)
	state.add_feed_post(npc.id, npc.name, npc.handle, String(Util.pick(rng, StoryData.FEED_POSTS["flop"])), "flop", 80 + rng.randi_range(0, 160), 11)
	state.add_headline(StoryData.HEADLINE_TEMPLATES["flop"].format({"a": npc.name, "song": song.title}), "flop")


static func _judge_and_host_posts(state: GameState, rng: RandomNumberGenerator) -> void:
	var judges: Array = state.season.get("judges", [])
	if not judges.is_empty() and rng.randf() < 0.65:
		var jid: String = String(Util.pick(rng, judges))
		var judge: Dictionary = state.npcs[jid]
		var player: Dictionary = state.player
		var praise := rng.randf() < clampf(0.5 + float(judge.get("affinity_player", 0)) / 80.0 + (0.12 if judge.favorites.get("player", false) else 0.0), 0.15, 0.9)
		var text := ""
		if praise:
			text = "I said it before and I will say it again: %s is one to watch. %s" % [player.name, judge.catchphrase]
			state.player["likeability"] = clampi(int(state.player.likeability) + 1, 0, 100)
		else:
			text = "Talent is not enough, %s. I am still waiting for the whole package. %s" % [player.name, judge.catchphrase]
		state.add_feed_post(jid, judge.name, judge.handle, text, "judge", 400 + rng.randi_range(0, 900), 60 + rng.randi_range(0, 90))
	if rng.randf() < 0.35:
		var jids2: Array = state.season.get("judges", [])
		if jids2.size() >= 2:
			var j: Dictionary = state.npcs[String(Util.pick(rng, jids2))]
			var feud_id := String(j.get("feuds", [""])[0])
			if feud_id != "" and state.npcs.has(feud_id):
				var other: Dictionary = state.npcs[feud_id]
				state.add_headline("Judge feud: %s and %s disagree about this season's frontrunner." % [j.name, other.name], "feud")
	var host_id := String(state.season.get("host", ""))
	if host_id != "" and state.npcs.has(host_id) and rng.randf() < 0.4:
		var host: Dictionary = state.npcs[host_id]
		var line: String = String(Util.pick(rng, ["Tonight is why we do live television. Do not touch that dial.", "A little bird told me there is a twist coming. I am the bird.", "Reminder: your vote is your voice. Use it before midnight.", "I have seen the rehearsal footage. You are not ready for Saturday."]))
		state.add_feed_post(host_id, host.name, host.handle, line, "host", 300 + rng.randi_range(0, 700), 30 + rng.randi_range(0, 60))


static func _scandal_gossip(state: GameState, rng: RandomNumberGenerator) -> void:
	if int(state.player.get("scandal_heat", 0)) >= 2 and rng.randf() < 0.7:
		var line: String = String(Util.pick(rng, ["Insiders say %s is 'difficult' backstage. Sources close to the show disagree.", "Gossip column: %s's diva reputation is growing faster than the fanbase.", "Rumour mill: has %s lost the dressing room?"]))
		state.add_headline(line % state.player.name, "gossip")
		state.add_like(-1)
	elif rng.randf() < 0.18:
		var active: Array = state.season.get("active", [])
		if not active.is_empty():
			var npc: Dictionary = state.npcs[String(Util.pick(rng, active))]
			state.add_headline("Gossip column: %s was spotted rehearsing until 02:00. Nerves or ambition?" % npc.name, "gossip")
