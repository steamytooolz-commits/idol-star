class_name NPCFactory
extends RefCounted
## Builds contestants, judges and industry staff. Every NPC carries a backstory,
## goals, traits, relationships and a memory list that survives across seasons.


static func unique_name(r: RandomNumberGenerator, used: Dictionary) -> String:
	for attempt in 50:
		var nm: String = String(Util.pick(r, WorldData.FIRST_NAMES)) + " " + String(Util.pick(r, WorldData.LAST_NAMES))
		if not used.has(nm):
			used[nm] = true
			return nm
	var base: String = String(Util.pick(r, WorldData.FIRST_NAMES)) + " " + String(Util.pick(r, WorldData.LAST_NAMES))
	for suffix in [" Jr", " II", " III", " IV", " V"]:
		if not used.has(base + suffix):
			used[base + suffix] = true
			return base + suffix
	used[base] = true
	return base


static func handle_for(name: String) -> String:
	return "@" + name.to_lower().replace(" ", "")


static func _base_npc(id: String, name: String, role: String, season_no: int) -> Dictionary:
	return {
		"id": id, "name": name, "handle": handle_for(name), "role": role,
		"archetype_key": "", "archetype": "", "traits": [], "region": "GP", "voice_type": "Mezzo",
		"age": 25, "genre": "", "stats": {}, "fans": 0, "likeability": 55, "reputation": 0,
		"affinity_player": 0, "memory": [], "backstory": "", "goal": "",
		"status": "active", "friend_ids": [], "rival_ids": [], "partner_id": "",
		"last_song": "", "season": season_no, "group_style": "", "scout_note": "",
	}


static func make_contestant(r: RandomNumberGenerator, used_names: Dictionary, idx: int, season_no: int, forced_arch: String = "") -> Dictionary:
	var arch: Dictionary = {}
	if forced_arch != "":
		for a in PeopleData.ARCHETYPES:
			if a.key == forced_arch:
				arch = a
	if arch.is_empty():
		arch = Util.pick(r, PeopleData.ARCHETYPES)
	var nm := unique_name(r, used_names)
	var npc := _base_npc("c_s%d_%d" % [season_no, idx], nm, "contestant", season_no)
	var weights: Array = []
	for rk in WorldData.REGION_KEYS:
		weights.append(WorldData.REGIONS[rk].weight)
	var region_idx := Util.weighted_index(r, weights)
	var region: String = WorldData.REGION_KEYS[region_idx]
	var voices: Array = arch.voice
	var voice_type: String = Util.pick(r, voices) if not voices.is_empty() else Util.pick(r, WorldData.VOICE_ORDER)
	var tier := mini(6, season_no - 1) * 2
	var stats := {}
	for k in ["vocal", "breath", "dance", "charisma", "nerve"]:
		stats[k] = int(clampf(float(r.randi_range(42, 62) + tier + int(arch.mods.get(k, 0))), 24.0, 88.0))
	var city: String = String(Util.pick(r, WorldData.CITIES))
	var fmt := {"name": nm, "city": city, "region_name": WorldData.REGIONS[region].name, "genre": arch.genre}
	npc["archetype_key"] = arch.key
	npc["archetype"] = arch.title
	npc["traits"] = Util.pick_unique(r, arch.traits + WorldData.TRAITS, 3)
	npc["region"] = region
	npc["voice_type"] = voice_type
	npc["age"] = r.randi_range(18, 34)
	npc["genre"] = arch.genre
	npc["stats"] = stats
	npc["fans"] = r.randi_range(int(arch.fans[0]), int(arch.fans[1])) + tier * 90
	npc["likeability"] = r.randi_range(45, 74)
	npc["reputation"] = r.randi_range(-4, 8)
	npc["backstory"] = String(Util.pick(r, arch.bios)).format(fmt)
	npc["goal"] = String(Util.pick(r, arch.goals)).format(fmt)
	var bias: Dictionary = arch.group_bias
	var style_keys := ["great", "lazy", "saboteur"]
	var style_idx := Util.weighted_index(r, [bias[style_keys[0]], bias[style_keys[1]], bias[style_keys[2]]])
	npc["group_style"] = style_keys[style_idx]
	var gs: Dictionary = WorldData.GROUP_STYLES[npc["group_style"]]
	npc["scout_note"] = String(Util.pick(r, gs.notes)) if gs.has("notes") else ""
	return npc


static func make_judge(r: RandomNumberGenerator, used_names: Dictionary, idx: int, season_no: int, arch: Dictionary) -> Dictionary:
	var nm := unique_name(r, used_names)
	var npc := _base_npc("j_s%d_%d" % [season_no, idx], nm, "judge", season_no)
	npc["archetype_key"] = arch.key
	npc["archetype"] = arch.title
	npc["traits"] = Util.pick_unique(r, WorldData.TRAITS, 3)
	npc["region"] = arch.region_pref
	npc["voice_type"] = arch.voice_pref
	npc["genre"] = arch.tastes.keys()[0]
	npc["tastes"] = arch.tastes.duplicate(true)
	npc["harshness"] = arch.harshness
	npc["focus"] = arch.focus
	npc["voice_pref"] = arch.voice_pref
	npc["region_pref"] = arch.region_pref
	npc["catchphrase"] = arch.catchphrase
	npc["bias"] = arch.bias
	npc["mood"] = 1.0
	npc["favorites"] = {}
	npc["feuds"] = []
	npc["status"] = "judge"
	var fmt := {"name": nm, "region_name": WorldData.REGIONS[arch.region_pref].name, "genre": arch.tastes.keys()[0]}
	npc["backstory"] = String(Util.pick(r, PeopleData.JUDGE_BIO_TEMPLATES)).format(fmt)
	npc["goal"] = String(Util.pick(r, PeopleData.JUDGE_GOAL_TEMPLATES))
	npc["age"] = r.randi_range(34, 58)
	npc["likes_about"] = arch.bias
	return npc


static func make_host(r: RandomNumberGenerator, used_names: Dictionary, season_no: int) -> Dictionary:
	var tpl: Dictionary = Util.pick(r, PeopleData.HOST_TEMPLATES)
	var nm := unique_name(r, used_names)
	var npc := _base_npc("h_s%d" % season_no, nm, "host", season_no)
	npc["archetype_key"] = tpl.key
	npc["archetype"] = tpl.title
	npc["traits"] = Util.pick_unique(r, WorldData.TRAITS, 3)
	npc["status"] = "host"
	npc["backstory"] = tpl.bio
	npc["goal"] = "Keep the live audience on the edge of their seats."
	npc["catchphrase"] = "Live from the Idol Star stage, this is your Saturday night!"
	npc["friend_ids"] = []
	return npc


static func make_mentor(r: RandomNumberGenerator, used_names: Dictionary, idx: int, season_no: int, tpl: Dictionary) -> Dictionary:
	var nm := unique_name(r, used_names)
	var npc := _base_npc("m_s%d_%d" % [season_no, idx], nm, "mentor", season_no)
	npc["archetype_key"] = tpl.key
	npc["archetype"] = tpl.title
	npc["genre"] = tpl.genre
	npc["traits"] = Util.pick_unique(r, WorldData.TRAITS, 3)
	npc["region"] = String(Util.pick(r, WorldData.REGION_KEYS))
	npc["voice_type"] = String(Util.pick(r, WorldData.VOICE_ORDER))
	npc["status"] = "mentor"
	npc["backstory"] = tpl.bio
	npc["style"] = tpl.style
	npc["advice"] = tpl.advice
	npc["goal"] = "Pass on what the business took years to teach."
	npc["catchphrase"] = tpl.style
	npc["fans"] = r.randi_range(9000, 40000)
	return npc


static func make_legend_mentor(winner_npc: Dictionary, season_no: int, idx: int, tpl: Dictionary) -> Dictionary:
	var npc := _base_npc("m_s%d_%d" % [season_no, idx], winner_npc.name, "mentor", season_no)
	npc["archetype_key"] = "legend"
	npc["archetype"] = "Returning Champion"
	npc["genre"] = winner_npc.genre
	npc["traits"] = winner_npc.traits.duplicate()
	npc["region"] = winner_npc.region
	npc["voice_type"] = winner_npc.voice_type
	npc["status"] = "mentor"
	npc["backstory"] = "Won Idol Star Season %d. Back on the stage to help a new cast find their nerve." % int(winner_npc.get("won_season", season_no - 1))
	npc["style"] = "Been there, won that."
	npc["advice"] = "The cameras can smell fear. Breathe, then give them the truth."
	npc["goal"] = "Guide an artist past the moment that once scared them."
	npc["catchphrase"] = "I sat in that chair. Listen to me."
	npc["fans"] = int(winner_npc.get("fans", 50000))
	npc["is_legend"] = true
	npc["legend_of"] = winner_npc.id
	return npc


static func make_producer(r: RandomNumberGenerator, used_names: Dictionary, idx: int, season_no: int, tpl: Dictionary) -> Dictionary:
	var nm := unique_name(r, used_names)
	var npc := _base_npc("pr_s%d_%d" % [season_no, idx], nm, "producer", season_no)
	npc["archetype_key"] = tpl.key
	npc["archetype"] = tpl.title
	npc["traits"] = Util.pick_unique(r, WorldData.TRAITS, 3)
	npc["tastes"] = tpl.tastes.duplicate(true)
	npc["harshness"] = tpl.harshness
	npc["focus"] = tpl.focus
	npc["voice_pref"] = ""
	npc["region_pref"] = ""
	npc["catchphrase"] = "Television is a cruel editor."
	npc["bias"] = "Thinks about running order, rehearsal time and what the audience at home will remember."
	npc["status"] = "producer"
	npc["backstory"] = tpl.bio
	npc["goal"] = "Make a season that people talk about on Monday."
	npc["mood"] = 1.0
	npc["favorites"] = {}
	npc["feuds"] = []
	return npc


static func make_manager(r: RandomNumberGenerator, used_names: Dictionary, idx: int, season_no: int, tpl: Dictionary) -> Dictionary:
	var nm := unique_name(r, used_names)
	var npc := _base_npc("mg_s%d_%d" % [season_no, idx], nm, "manager", season_no)
	npc["archetype_key"] = tpl.key
	npc["archetype"] = tpl.title
	npc["traits"] = Util.pick_unique(r, WorldData.TRAITS, 3)
	npc["pct"] = tpl.pct
	npc["skill"] = tpl.skill
	npc["signing_fee"] = tpl.signing_fee
	npc["status"] = "manager"
	npc["backstory"] = tpl.bio
	npc["goal"] = "Turn a talented singer into a brand that pays."
	npc["catchphrase"] = "Let me make a few calls."
	return npc


static func make_lawyer(r: RandomNumberGenerator, used_names: Dictionary, season_no: int, tpl: Dictionary) -> Dictionary:
	var nm := unique_name(r, used_names)
	var npc := _base_npc("lw_s%d" % season_no, nm, "lawyer", season_no)
	npc["archetype_key"] = "lawyer"
	npc["archetype"] = tpl.title
	npc["traits"] = Util.pick_unique(r, WorldData.TRAITS, 3)
	npc["fee"] = tpl.fee
	npc["review_fee"] = tpl.review_fee
	npc["status"] = "lawyer"
	npc["backstory"] = tpl.bio
	npc["goal"] = "Make sure the artist keeps a fair share."
	npc["catchphrase"] = "Show me the clause nobody reads."
	return npc
