class_name Arcs
extends RefCounted
## Season variety: extra contestant archetypes, side NPCs with their own lives,
## per-season story arcs, and a per-season twist (Callback, Focus Group or
## Judges' Song Choice). Everything is deterministic from the save seed, so no
## two seasons play the same, and every addition is optional and save-safe.

const EXTRA_ARCHETYPES := [
	{"key": "jazz", "title": "The Jazz Nomad", "genre": "Soul", "voice": ["Alto", "Mezzo", "Baritone"], "mods": {"vocal": 8, "breath": 6, "dance": -4, "charisma": 4, "nerve": 2}, "fans": [120, 500], "traits": ["Night owl", "Sarcastic", "Perfectionist", "Romantic"], "group_bias": {"great": 0.6, "lazy": 0.24, "saboteur": 0.16},
		"bios": ["{name} learned to improvise in a {city} hotel bar, playing to six people and one very attentive waiter.", "{name} carries a battered songbook from gig to gig. Every room is a rehearsal for the one that matters."],
		"goals": ["Scat on live TV without losing the tune.", "Turn one old standard into a modern hit.", "Prove that swing never went out of style."]},
	{"key": "punk", "title": "The Garage Firebrand", "genre": "Rock", "voice": ["Tenor", "Alto", "Baritone"], "mods": {"vocal": 4, "breath": 2, "dance": 2, "charisma": 8, "nerve": 12}, "fans": [100, 420], "traits": ["Fearless", "Stubborn", "Loyal", "Chaotic"], "group_bias": {"great": 0.42, "lazy": 0.3, "saboteur": 0.28},
		"bios": ["{name} started a band in a {city} garage with three chords and a borrowed amp. The neighbours still complain.", "Every song {name} writes is a little too loud and a little too honest. That is the point."],
		"goals": ["Play one song on national TV with the amp at full volume.", "Show the judges that raw can be brilliant.", "Get the whole audience on their feet."]},
	{"key": "lullaby", "title": "The Lullaby Voice", "genre": "Afro-Pop", "voice": ["Soprano", "Mezzo", "Alto"], "mods": {"vocal": 6, "breath": 10, "dance": -6, "charisma": 6, "nerve": -4}, "fans": [80, 360], "traits": ["Empathetic", "Shy", "Grateful", "Perfectionist"], "group_bias": {"great": 0.66, "lazy": 0.2, "saboteur": 0.14},
		"bios": ["{name} used to sing {region_name} lullabies to younger cousins. The family says the big stage was always waiting.", "A quiet voice from {city} that makes a stadium go still. {name} still whispers before every note."],
		"goals": ["Sing a full song without apologising.", "Make one judge put down their pen and just listen.", "Hear a crowd go quiet at the first line."]},
	{"key": "hustler", "title": "The Hustler", "genre": "Amapiano", "voice": ["Alto", "Mezzo", "Tenor"], "mods": {"vocal": -2, "breath": 2, "dance": 10, "charisma": 10, "nerve": 6}, "fans": [700, 1600], "traits": ["Strategic", "Charismatic", "Competitive", "Restless"], "group_bias": {"great": 0.3, "lazy": 0.36, "saboteur": 0.34},
		"bios": ["{name} has promoted gigs in {city} since school. Now {name} is the act, and the hustle is the same.", "Nobody works a room or a timeline like {name}. The question is whether the voice can carry the noise."],
		"goals": ["Turn attention into votes.", "Outwork everyone in the room.", "Get the brand deals after the crown."]},
]

const EXTRA_JUDGES := [
	{"key": "broadway_heart", "title": "The Broadway Heart", "tastes": {"Pop": 2, "Soul": 2, "Dance": 2, "Gospel": 1, "R&B": 1, "Afro-Pop": 1, "Amapiano": 0, "Rock": -1}, "harshness": 0.5, "focus": "emotion", "voice_pref": "Mezzo", "region_pref": "KZN", "catchphrase": "Make me believe the last line.", "bias": "Rewards a story told well and a big finish. Sees through empty technique."},
	{"key": "hit_doctor", "title": "The Hit Doctor", "tastes": {"Pop": 3, "Amapiano": 2, "Dance": 2, "Afro-Pop": 2, "R&B": 1, "Soul": 0, "Gospel": 0, "Rock": -1}, "harshness": 0.64, "focus": "timing", "voice_pref": "Alto", "region_pref": "GP", "catchphrase": "I am listening for the hook.", "bias": "Counts every beat. Loves a chorus that lands and punishes a lazy ending."},
	{"key": "opera_baron", "title": "The Opera Baron", "tastes": {"Gospel": 2, "Soul": 2, "Rock": 1, "Pop": 0, "R&B": 0, "Afro-Pop": -1, "Dance": -2, "Amapiano": -2}, "harshness": 0.74, "focus": "breath", "voice_pref": "Soprano", "region_pref": "WC", "catchphrase": "The breath is the architecture.", "bias": "Demands true breath control and pitch. Harsh on production tricks."},
	{"key": "social_judge", "title": "The People's Judge", "tastes": {"Amapiano": 2, "Afro-Pop": 2, "Pop": 2, "Dance": 2, "R&B": 1, "Gospel": 1, "Soul": 1, "Rock": 0}, "harshness": 0.38, "focus": "dance", "voice_pref": "Tenor", "region_pref": "EC", "catchphrase": "The timeline has already decided. I am just the messenger.", "bias": "Generous, funny, and very online. Rewards likeability and a moment people will repost."},
]

const EXTRA_MENTORS := [
	{"key": "theatre", "genre": "Pop", "title": "Musical Theatre Director", "style": "Story first. Then the belt.", "bio": "Directed hit musicals in Johannesburg and London. Knows how to fill a stage with one chair and one voice.", "advice": "Decide what you want the audience to feel in the last line. Then sing backwards from that."},
	{"key": "country", "genre": "Rock", "title": "Storyteller Songwriter", "style": "Three chords and the truth.", "bio": "Wrote songs that outlived three record labels. Believes a simple story beats a clever run.", "advice": "You do not need the fastest notes. You need the line people remember on the way home."},
	{"key": "afrobeat", "genre": "Afro-Pop", "title": "Afrobeat Groove Coach", "style": "Joy is the rhythm.", "bio": "Toured arenas from Lagos to Accra. Says the crowd can hear a fake smile.", "advice": "Feel the rhythm in your feet, not in your head. The crowd will follow."},
	{"key": "indie", "genre": "Pop", "title": "Indie Artist Coach", "style": "Stay strange.", "bio": "Built a loyal following without radio. Teaches artists to make a small room feel like theirs.", "advice": "Ignore the cameras for one verse. Sing to the person in the back row and the room will find you."},
]

const SIDE_ROLES := [
	{"role": "coach", "title": "Vocal Coach", "names": ["Mmabatho Khumalo", "Elsa van Wyk"], "bio": "Keeps your voice healthy through a long season. Vocal sessions and emergency rescues.", "trait": "Perfectionist"},
	{"role": "stylist", "title": "Show Stylist", "names": ["Tebogo Mokoena", "Rashid Adams"], "bio": "Dresses the contestants for camera and stage. Knows what a colour does under lights.", "trait": "Charismatic"},
	{"role": "journalist", "title": "Showbiz Journalist", "names": ["Lerato Dube", "Candice Naidoo"], "bio": "Writes the stories that follow you through the season. Can help you or haunt you.", "trait": "Sarcastic"},
	{"role": "fanclub", "title": "Fan Club President", "names": ["Zinhle Mabaso", "Kobus Pretorius"], "bio": "Runs your fan club: posters, phone banks and the group chat that never sleeps.", "trait": "Loyal"},
]

const ARCS := ["frontrunner", "underdog", "villain", "redemption", "comeback", "wildcard", "peacemaker"]
const ARC_LABELS := {"frontrunner": "Frontrunner", "underdog": "Underdog", "villain": "Villain", "redemption": "Redemption", "comeback": "Comeback", "wildcard": "Wildcard", "peacemaker": "Peacemaker"}
const ARC_BEATS := {
	"frontrunner": ["%s is the one to beat and the judges know it.", "%s set the bar again in rehearsal. Nobody matched it."],
	"underdog": ["%s is winning people over one small venue at a time.", "Nobody watched %s in auditions. They are watching now."],
	"villain": ["%s says exactly what the room is too polite to say.", "Another contestant rattled by %s's backstage comments."],
	"redemption": ["%s is singing like someone with something to prove.", "%s has turned last season's failure into fuel."],
	"comeback": ["%s came back through the front door and is not leaving quietly.", "%s after a tough week: 'I have been through worse than this.'"],
	"wildcard": ["You never know which %s will walk on stage. That is the thrill.", "%s went from bonkers to brilliant in one song."],
	"peacemaker": ["When the drama starts, everyone finds %s first.", "%s calmed a tense rehearsal with a joke and a song."],
}
const TWISTS := [
	{"id": "callback", "title": "Callback Twist", "desc": "Auditions feel looser: the room gives singers a second look. Audition performances earn +1.5."},
	{"id": "focus_group", "title": "Focus Group Twist", "desc": "A small group of voters and industry insiders watches the live shows. Live shows and the finale earn +1.0."},
	{"id": "judges_song", "title": "Judges' Song Choice Twist", "desc": "The panel helps pick songs. A song scores +1.0 extra with you when it matches a judge's favourite genre."},
]


static func make_contestant(r: RandomNumberGenerator, used_names: Dictionary, idx: int, season_no: int) -> Dictionary:
	var arch: Dictionary = Util.pick(r, EXTRA_ARCHETYPES)
	var nm := NPCFactory.unique_name(r, used_names)
	var npc := NPCFactory._base_npc("c_s%d_%d" % [season_no, idx], nm, "contestant", season_no)
	var weights: Array = []
	for rk in WorldData.REGION_KEYS:
		weights.append(WorldData.REGIONS[rk].weight)
	var region: String = String(WorldData.REGION_KEYS[Util.weighted_index(r, weights)])
	var voices: Array = arch.voice
	var voice_type := String(Util.pick(r, voices))
	var tier := mini(6, season_no - 1) * 2
	var stats := {}
	for k in ["vocal", "breath", "dance", "charisma", "nerve"]:
		stats[k] = int(clampf(float(r.randi_range(42, 62) + tier + int(arch.mods.get(k, 0))), 24.0, 88.0))
	var city := String(Util.pick(r, WorldData.CITIES))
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
	var style_idx := Util.weighted_index(r, [bias["great"], bias["lazy"], bias["saboteur"]])
	npc["group_style"] = style_keys[style_idx]
	var gs: Dictionary = WorldData.GROUP_STYLES[npc.group_style]
	npc["scout_note"] = String(Util.pick(r, gs.notes)) if gs.has("notes") else ""
	return npc


static func apply(state: GameState) -> void:
	# Called at the end of SeasonFlow.start_season. Safe to call twice.
	if bool(state.season.get("arcs_applied", false)):
		return
	state.season["arcs_applied"] = true
	var season_no := int(state.season.get("number", 1))
	var rng := Util.rng(state.seed_value, "arcs", season_no)
	# 1. Side NPCs: vocal coach, stylist, journalist, fan club president.
	var used := {}
	for id in state.npcs.keys():
		used[state.npcs[id].name] = true
	var side_ids: Array = []
	for spec in SIDE_ROLES:
		var nm := String(spec.names[absi(state.seed_value + season_no * 7 + String(spec.role).hash()) % spec.names.size()])
		if used.has(nm):
			nm = nm + " II"
		used[nm] = true
		var npc := NPCFactory._base_npc("%s_s%d" % [String(spec.role), season_no], nm, String(spec.role), season_no)
		npc["archetype"] = String(spec.title)
		npc["traits"] = [String(spec.trait)]
		npc["backstory"] = String(spec.bio)
		npc["goal"] = "Do their job well and spot the next star before anyone else does."
		npc["affinity_player"] = 0
		state.npcs[npc.id] = npc
		side_ids.append(npc.id)
	state.season["side_npcs"] = side_ids
	# 2. Story arcs for the active cast, spread evenly.
	var active: Array = state.season.get("active", [])
	var arcs: Dictionary = {}
	for i in range(active.size()):
		var cid := String(active[i])
		var arc := String(ARCS[(i + int(rng.randi_range(0, ARCS.size() - 1))) % ARCS.size()])
		arcs[cid] = arc
		if state.npcs.has(cid):
			state.npcs[cid]["arc"] = arc
			state.npcs[cid]["arc_label"] = String(ARC_LABELS.get(arc, arc))
	state.season["arcs"] = arcs
	# 3. The season twist.
	var twist: Dictionary = TWISTS[absi(state.seed_value + season_no * 31) % TWISTS.size()]
	state.season["twist"] = String(twist.id)
	state.season["twist_title"] = String(twist.title)
	state.add_headline("Season %d twist: %s. %s" % [season_no, String(twist.title), String(twist.desc)], "twist")


static func twist_bonus(state: GameState, event: Dictionary, song: Dictionary) -> Array:
	# Returns [bonus, note] for the season twist on this performance.
	var twist := String(state.season.get("twist", ""))
	var kind := String(event.get("kind", ""))
	if twist == "callback" and kind.begins_with("audition"):
		return [1.5, "Callback twist: +1.5 on auditions."]
	if twist == "focus_group" and kind in ["live", "finale_theme", "finale"]:
		return [1.0, "Focus group twist: +1.0 on live shows."]
	if twist == "judges_song":
		var genre := String(song.get("genre", ""))
		for jid in state.season.get("judges", []):
			if state.npcs.has(jid):
				var judge: Dictionary = state.npcs[jid]
				if float(judge.get("tastes", {}).get(genre, 0.0)) >= 2.5:
					return [1.0, "Judges' song choice: %s loves this genre. +1.0." % String(judge.name)]
	return [0.0, ""]


static func tick(state: GameState) -> void:
	# Daily arc beats: a couple of active contestants get a storyline moment.
	var arcs: Dictionary = state.season.get("arcs", {})
	var active: Array = state.season.get("active", [])
	if arcs.is_empty() or active.is_empty():
		return
	var rng := Util.rng(state.seed_value, "arc_tick", state.day * 53 + int(state.season.get("number", 1)))
	var ids := Util.pick_unique(rng, active, mini(2, active.size()))
	for id in ids:
		var cid := String(id)
		if not state.npcs.has(cid):
			continue
		var npc: Dictionary = state.npcs[cid]
		var arc := String(arcs.get(cid, "wildcard"))
		var lines: Array = ARC_BEATS.get(arc, ARC_BEATS["wildcard"])
		var line := String(Util.pick(rng, lines)) % String(npc.name)
		match arc:
			"frontrunner":
				state.add_headline(line, "arc")
				npc["stats"]["vocal"] = minf(95.0, float(npc.stats.get("vocal", 50.0)) + 0.4)
			"underdog":
				var gain := 60 + rng.randi_range(20, 140)
				npc["fans"] = int(npc.fans) + gain
				state.add_feed_post(cid, String(npc.name), String(npc.handle), line, "hype", 300 + gain, 24)
			"villain":
				state.add_headline(line, "feud")
				npc["likeability"] = clampi(int(npc.likeability) - 1, 0, 100)
				if String(state.player.get("rival_id", "")) == "":
					state.player["rival_id"] = cid
			"redemption", "comeback":
				npc["stats"]["nerve"] = minf(95.0, float(npc.stats.get("nerve", 50.0)) + 0.5)
				state.add_headline(line, "arc")
			"peacemaker":
				npc["likeability"] = clampi(int(npc.likeability) + 1, 0, 100)
				if rng.randf() < 0.5:
					state.add_feed_post(cid, String(npc.name), String(npc.handle), line, "gratitude", 220 + rng.randi_range(0, 300), 20)
			_:
				npc["fans"] = int(npc.fans) + rng.randi_range(10, 90)
				state.add_feed_post(cid, String(npc.name), String(npc.handle), line, "hype", 180 + rng.randi_range(0, 300), 18)
