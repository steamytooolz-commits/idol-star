class_name Tutorial
extends RefCounted
## Guided first-launch tutorial. Each step highlights a real control and waits
## for the player to do the action (or press Next for reading steps). Progress
## lives in Loc.settings["tutorial"] so it can be skipped and replayed.

const KEY := "tutorial"

const STEPS := [
	{"id": "welcome", "title": "Welcome to Idol Star", "text": "You are about to audition for the biggest singing show in the country. This short tour shows you every button. You can skip it now and replay it any time from Settings.", "target": "", "wait": ""},
	{"id": "create_name", "title": "Name your singer", "text": "Type a stage name in the box. It is the name the host, the judges and the voters will use all season.", "target": "create.name", "wait": ""},
	{"id": "create_voice", "title": "Pick a voice type", "text": "Voice type sets your vocal range. Soprano and Tenor reach the high notes, Alto and Baritone sit lower. Tap the Voice Type picker and choose one. The description under it updates.", "target": "create.voice", "wait": ""},
	{"id": "create_start", "title": "Choose style and start", "text": "Pick a music style that suits you, then tap Start. Your style sets your starting genre skill and which songs fit you best.", "target": "create.start", "wait": ""},
	{"id": "home_hero", "title": "Your home hub", "text": "This card is you: fans, money, reputation, likeability, energy and voice health. Energy is spent by actions and comes back when you sleep. If burnout gets high, your scores drop.", "target": "home.hero", "wait": ""},
	{"id": "home_actions", "title": "Action points", "text": "Each day gives you 3 action points. Every action costs 1 point and some energy. Tap Vocal Drill to train once now.", "target": "home.actions", "wait": "action_done"},
	{"id": "home_goals", "title": "Daily goals and streak", "text": "Three goals are chosen each day. Finish at least 2 to grow your streak. Finish all 3 for a cash and fan bonus at day end. The goals reset each morning.", "target": "home.goals", "wait": ""},
	{"id": "home_phone", "title": "Your phone", "text": "Your phone holds calls, text messages, email and voicemail from contestants, judges, mentors and the industry. Open the Phone app now. Unread items show a badge.", "target": "home.phone", "wait": "phone_opened"},
	{"id": "home_calendar", "title": "The calendar", "text": "The calendar shows the whole season: auditions, theatre week, the Top 20 showcase, live shows, results nights and the finale. Open it now to see the road ahead.", "target": "home.calendar", "wait": "calendar_opened"},
	{"id": "home_event", "title": "Your audition", "text": "Today's main event is your first audition. Tap Go to Event when you are ready. Pick a song, an arrangement, an emotion and a stage plan, then perform.", "target": "home.event", "wait": "event_started"},
	{"id": "prep", "title": "Set the stage", "text": "Pick a song that fits your voice, an arrangement (Band, Stripped, Full Stage, Acoustic or Choir), an emotion that matches the song, then plan harmony, crowd work, camera cues and props. Good plans add a small score bonus; bad ones cost you.", "target": "modal", "wait": "performance_started"},
	{"id": "performance", "title": "The performance", "text": "Tap the falling note in the left, middle or right lane as it reaches the line. Hold BREATH when the cyan bar shows. Hit the dance arrows in order. Missed notes lower pitch and timing. Finish the song to get your score.", "target": "performance", "wait": "performance_done"},
	{"id": "result", "title": "Critique, score and votes", "text": "Each judge gives a score out of 10 and a written critique based on pitch, timing, breath, dance and emotion, plus their own taste and memory of you. Live shows add the public vote and your vote share. Read the table, then continue.", "target": "result", "wait": ""},
	{"id": "home_end_day", "title": "Save and advance the day", "text": "The game autosaves after every action. Tap End Day on the home hub when you are done. The world moves on, NPCs act, your energy recovers, and the next day begins. That ends the tour. Have a great season!", "target": "home.end_day", "wait": "day_ended"},
]

const HELP_SECTIONS := [
	["Daily rhythm", "Each day has 3 action points and 3 daily goals. Actions cost energy. When you finish the day's main event the day ends. Rest Until Next Event skips empty days but breaks your streak. Weekly living costs come out every 7 days."],
	["Actions", "Vocal Drill, Breath Work, Dance Class and Genre Lesson raise stats and genre skill. Rehearse Set adds up to +12 next-performance bonus and raises your stage-plan budget. Vocal Rest restores energy, strain and burnout. Side Gig earns cash. Social Post, Media Day, Phone and People actions change fans, reputation and relationships. Too much strain can cost you your voice for 2 days."],
	["Auditions", "Producer round: 2 YES of 3 needed. Judge round: 3 YES of 4 needed. Each judge scores pitch, timing, breath, dance and emotion, then adds their taste, their current mood and their memory of you. A rival's planned song can be stolen, but they remember it."],
	["Theatre week", "Group night: pick a partner. Great partners lift your score, lazy partners drag it, saboteurs sink it. Then sing a solo for the judges. The field is cut to the Top 20 for the showcase."],
	["Top 20 showcase", "The judges cut the field to 10 live finalists. Song choice, arrangement and stage plan all count."],
	["Live shows", "Live nights add the regional public vote. Choose a mentor, rehearse, plan your setlist risk and split rehearsal time between vocals, dance and staging. The overnight vote is decided by fanbase, performance score, likeability and region."],
	["Results nights", "The bottom group sings again. If you are in the bottom group you must win a sing-off. The judges have one save for the whole season. Bottom vote shares can be saved by a strong sing-off."],
	["Finale", "Five finalists sing a theme song, then an original coronation song. That night is 40% of your score and the coronation song 60%. The winner is 65% public vote and 35% judges' score. The champion gets R500 000, a car, a trophy and three deal offers."],
	["Arrangements and stage plan", "Band is a safe +1. Stripped rewards Vocal 65+. Full Stage rewards Dance 65+ and energy 50+. Acoustic needs Breath 60+. Choir needs Breath 60+ and a soulful or gospel song. Harmony, crowd work, camera cues and props add or subtract up to 3 points. Mismatched props or ignored sound limits hurt."],
	["Phone and NPCs", "Every named NPC has a relationship score, mood, schedule and memory. Talk, hang out, train, ask advice, apologise, gift, argue, negotiate or romance (optional). Calls, texts, email and voicemail arrive over the next in-game days. NPCs call for help, spread rumours, leak stories or defend you."],
	["Media day, fan club and press", "Media Day runs a three-question interview with real consequences for fans, likeability, reputation, scandal heat and relationships. Your fan club can pick its name, perks and campaigns. High scandal heat brings gossip."],
	["Seasons and twists", "Each season has a new cast, new judges and mentors, a returning champion as a legend mentor, and a twist: Callback, Focus Group or Judges' Song Choice. No two seasons play out the same."],
	["Career", "After the show (or whenever you have fans) release singles and albums, book tours and sign endorsements. Read the fine print: advances, royalty rates, buyouts and the 360 clause matter. A manager improves bookings; a lawyer renegotiates once."],
	["Four Chairs", "Side mode: coach a team. Blind auditions (one block per stage), battles with steals, knockouts with a save, live playoffs, a public instant save, then the finale. Saved separately."],
	["Store and DLC", "The Store has five optional content packs. With no Google Play account they unlock with a local test code or receipt file and are clearly marked as test mode. Base-game saves work with or without packs."],
	["Database, sync and privacy", "Progress is saved in a local, versioned database on this phone. Optional cloud sync is off by default and needs your own backend URL and key. The community feed and leaderboard work offline. Everything in the phone and online features is fictional and simulated."],
	["Controls", "Touch or click everything. Performance: tap the left, middle or right lane (desktop keys A, S, D), hold BREATH (Space) during cyan bars, tap arrows (arrow keys) for dance breaks."],
]


static func default_state() -> Dictionary:
	return {"active": false, "done": false, "step": 0}


static func normalize(tut: Variant) -> Dictionary:
	var out := default_state()
	if tut is Dictionary:
		out["active"] = bool(tut.get("active", false))
		out["done"] = bool(tut.get("done", false))
		out["step"] = clampi(int(tut.get("step", 0)), 0, STEPS.size())
	return out


static func load_state(settings: Dictionary) -> Dictionary:
	return normalize(settings.get(KEY, null))


static func store_state(settings: Dictionary, tut: Dictionary) -> void:
	settings[KEY] = normalize(tut)


static func step_at(tut: Dictionary, idx: int) -> Dictionary:
	if idx < 0 or idx >= STEPS.size():
		return {}
	return STEPS[idx]


static func current(tut: Dictionary) -> Dictionary:
	var t := normalize(tut)
	if not bool(t.active) or bool(t.done):
		return {}
	return step_at(t, int(t.step))


static func is_active(tut: Dictionary) -> bool:
	var t := normalize(tut)
	return bool(t.active) and not bool(t.done) and int(t.step) < STEPS.size()


static func start_if_new(settings: Dictionary) -> Dictionary:
	var t := load_state(settings)
	if bool(t.done) or bool(t.active):
		return t
	# A brand new install (no tutorial flag yet) starts the tour.
	t["active"] = true
	t["step"] = 0
	store_state(settings, t)
	return t


static func restart(settings: Dictionary) -> Dictionary:
	var t := {"active": true, "done": false, "step": 0}
	store_state(settings, t)
	return t


static func skip(settings: Dictionary) -> Dictionary:
	var t := load_state(settings)
	t["active"] = false
	t["done"] = true
	t["step"] = STEPS.size()
	store_state(settings, t)
	return t


static func next_step(tut: Dictionary) -> Dictionary:
	var t := normalize(tut)
	if not bool(t.active) or bool(t.done):
		return t
	t["step"] = int(t.step) + 1
	if int(t.step) >= STEPS.size():
		t["step"] = STEPS.size()
		t["done"] = true
		t["active"] = false
	return t


static func trigger_in(tut: Dictionary, token: String) -> Dictionary:
	var t := normalize(tut)
	if not bool(t.active) or bool(t.done):
		return t
	var st := step_at(t, int(t.step))
	if st.is_empty():
		return t
	if String(st.get("wait", "")) == token and token != "":
		return next_step(t)
	return t


static func trigger(settings: Dictionary, token: String) -> bool:
	var t := load_state(settings)
	if not bool(t.get("active", false)) or bool(t.get("done", false)):
		return false
	var before := int(t.step)
	var after := trigger_in(t, token)
	if int(after.step) != before:
		store_state(settings, after)
		return true
	store_state(settings, after)
	return false


static func target_for(tut: Dictionary) -> String:
	var st := current(tut)
	return String(st.get("target", ""))


static func needs_action(tut: Dictionary) -> bool:
	var st := current(tut)
	return String(st.get("wait", "")) != ""
