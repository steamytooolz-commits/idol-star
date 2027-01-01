class_name StagePlan
extends RefCounted
## Pre-show stage planning: arrangement, harmonies, crowd work, camera cues,
## stage props, and (for live shows) setlist risk, rehearsal split and mentor
## advice. The plan produces a small bounded score bonus that is added to the
## performance score before judges and voters see it.

const ARRANGEMENTS := {
	"Band": {"desc": "Safe +1. Backing singers and a live rhythm section.", "extra": "Band"},
	"Stripped": {"desc": "Just you and a piano. Rewards Vocal 65+ (+2), weak vocals -1.5.", "extra": "Stripped"},
	"Full Stage": {"desc": "Dancers, pyro and production. Rewards Dance 65+ and energy 50+ (+2.5), else -2.", "extra": "Full Stage"},
	"Acoustic": {"desc": "Guitar and voice. Breath 62+ earns +1.5, otherwise -1.0.", "extra": "Acoustic"},
	"Choir": {"desc": "Gospel choir behind you. Breath 60+ with a Gospel or Soul song earns +1.8, otherwise -1.5.", "extra": "Choir"},
}

const HARMONY := [
	{"id": "none", "label": "No harmony", "desc": "Sing it alone. No bonus, no risk."},
	{"id": "backing", "label": "Backing vocals", "desc": "Two session singers. Safe +0.8."},
	{"id": "rich", "label": "Rich choir stack", "desc": "Layered harmonies. +1.4 if Breath 62+, otherwise -1.0."},
]
const CROWD := [
	{"id": "none", "label": "Keep it focused", "desc": "No crowd work. No bonus, no risk."},
	{"id": "call", "label": "Call and response", "desc": "Get the room answering. +1.0 if Charisma 58+, otherwise -0.5."},
	{"id": "edge", "label": "Walk the stage edge", "desc": "High contact. +1.5 if Charisma 65+ and energy 50+, otherwise -1.0."},
	{"id": "speech", "label": "Heartfelt speech", "desc": "A short thank-you. +1.2 if Likeability 60+, otherwise -0.5."},
]
const CAMERA := [
	{"id": "none", "label": "Let the director choose", "desc": "No camera calls. No bonus, no risk."},
	{"id": "wide", "label": "Wide stage shot", "desc": "Show the whole stage. Safe +0.4."},
	{"id": "close", "label": "Close-up on the eyes", "desc": "Intimate. +1.0 if Vocal 60+, otherwise -0.5."},
	{"id": "chase", "label": "Camera chase", "desc": "Follow the movement. +1.2 if Dance 62+, otherwise -0.8."},
]
const PROPS := [
	{"id": "none", "label": "No props", "desc": "Clean stage. No bonus, no risk."},
	{"id": "mic_stand", "label": "Vintage mic stand", "desc": "Perfect for Stripped or Acoustic: +0.6, otherwise -0.3."},
	{"id": "pyro", "label": "Pyro and sparks", "desc": "Big and loud. +1.2 with Full Stage and Dance 60+ and energy 50+, otherwise -1.2."},
	{"id": "confetti", "label": "Confetti cannon", "desc": "Celebration. +0.8 if you have 3 000+ fans, otherwise -0.6."},
	{"id": "lantern", "label": "Lanterns and candles", "desc": "A tender picture. +1.0 on a Tender, Sad, Heartbreak, Yearning or Brooding song, otherwise -0.8."},
]
const RISKS := [
	{"id": "safe", "label": "Safe setlist", "desc": "Play the songs everyone expects. +0.3."},
	{"id": "bold", "label": "Bold arrangement", "desc": "One song, completely rebuilt. +1.0 if Vocal 62+, otherwise -1.2."},
	{"id": "gamble", "label": "Gamble on the crowd", "desc": "A risky song for a big payoff. +1.6 if you have 5 000+ fans, otherwise -1.5."},
]
const TENDER_MOODS := ["Tender", "Sad", "Heartbreak", "Yearning", "Brooding", "Blue"]
const REHEARSAL_POINTS := 10


static func default_plan(arrangement: String = "Band") -> Dictionary:
	return {"arrangement": arrangement, "harmony": "none", "crowd": "none", "camera": "none", "props": "none", "risk": "safe", "vocals": 4, "dance": 3, "staging": 3}


static func option_label(bank: Array, id: String) -> String:
	for o in bank:
		if String(o.id) == id:
			return String(o.label)
	return id


static func _stat(player: Dictionary, key: String) -> float:
	return float(player.get("stats", {}).get(key, 50.0))


static func arrangement_extra(arrangement: String, player: Dictionary, song: Dictionary) -> Array:
	# Returns [bonus, note]. Band, Stripped and Full Stage are scored inside
	# PerformanceLogic; Acoustic and Choir are scored here.
	if arrangement == "Acoustic":
		if _stat(player, "breath") >= 62.0:
			return [1.5, "Acoustic arrangement: +1.5 (breath 62+)."]
		return [-1.0, "Acoustic arrangement: -1.0 (breath under 62)."]
	if arrangement == "Choir":
		var genre_ok := String(song.get("genre", "")) in ["Gospel", "Soul"]
		if _stat(player, "breath") >= 60.0 and genre_ok:
			return [1.8, "Choir arrangement: +1.8 (breath 60+ and a Gospel or Soul song)."]
		return [-1.5, "Choir arrangement: -1.5 (needs breath 60+ and a Gospel or Soul song)."]
	return [0.0, ""]


static func evaluate(plan: Dictionary, ctx: Dictionary) -> Dictionary:
	var player: Dictionary = ctx.get("player", {})
	var song: Dictionary = ctx.get("song", {})
	var energy := float(ctx.get("energy", 100.0))
	var likeability := int(ctx.get("likeability", 50))
	var fans := int(ctx.get("fans", 0))
	var is_live := bool(ctx.get("is_live", false))
	var notes: Array = []
	var bonus := 0.0
	var arrangement := String(plan.get("arrangement", "Band"))
	if not ARRANGEMENTS.has(arrangement):
		arrangement = "Band"
	if not bool(ctx.get("is_singoff", false)):
		var arr := arrangement_extra(arrangement, player, song)
		bonus += float(arr[0])
		if String(arr[1]) != "":
			notes.append(String(arr[1]))
	match String(plan.get("harmony", "none")):
		"backing":
			bonus += 0.8
			notes.append("Backing vocals: +0.8.")
		"rich":
			if _stat(player, "breath") >= 62.0:
				bonus += 1.4
				notes.append("Rich harmonies: +1.4.")
			else:
				bonus -= 1.0
				notes.append("Rich harmonies: -1.0 (breath under 62).")
	match String(plan.get("crowd", "none")):
		"call":
			if _stat(player, "charisma") >= 58.0:
				bonus += 1.0
				notes.append("Crowd work (call and response): +1.0.")
			else:
				bonus -= 0.5
				notes.append("Crowd work (call and response): -0.5 (charisma under 58).")
		"edge":
			if _stat(player, "charisma") >= 65.0 and energy >= 50.0:
				bonus += 1.5
				notes.append("Crowd work (stage edge): +1.5.")
			else:
				bonus -= 1.0
				notes.append("Crowd work (stage edge): -1.0 (needs charisma 65+ and energy 50+).")
		"speech":
			if likeability >= 60:
				bonus += 1.2
				notes.append("Heartfelt speech: +1.2.")
			else:
				bonus -= 0.5
				notes.append("Heartfelt speech: -0.5 (likeability under 60).")
	match String(plan.get("camera", "none")):
		"wide":
			bonus += 0.4
			notes.append("Camera: wide stage shot +0.4.")
		"close":
			if _stat(player, "vocal") >= 60.0:
				bonus += 1.0
				notes.append("Camera: close-up +1.0.")
			else:
				bonus -= 0.5
				notes.append("Camera: close-up -0.5 (vocal under 60).")
		"chase":
			if _stat(player, "dance") >= 62.0:
				bonus += 1.2
				notes.append("Camera: chase +1.2.")
			else:
				bonus -= 0.8
				notes.append("Camera: chase -0.8 (dance under 62).")
	match String(plan.get("props", "none")):
		"mic_stand":
			if arrangement in ["Stripped", "Acoustic"]:
				bonus += 0.6
				notes.append("Prop: vintage mic stand +0.6.")
			else:
				bonus -= 0.3
				notes.append("Prop: vintage mic stand -0.3 (only suits Stripped or Acoustic).")
		"pyro":
			if arrangement == "Full Stage" and _stat(player, "dance") >= 60.0 and energy >= 50.0:
				bonus += 1.2
				notes.append("Prop: pyro +1.2.")
			else:
				bonus -= 1.2
				notes.append("Prop: pyro -1.2 (needs Full Stage, dance 60+ and energy 50+).")
		"confetti":
			if fans >= 3000:
				bonus += 0.8
				notes.append("Prop: confetti +0.8.")
			else:
				bonus -= 0.6
				notes.append("Prop: confetti -0.6 (needs 3 000+ fans).")
		"lantern":
			if String(song.get("mood", "")) in TENDER_MOODS:
				bonus += 1.0
				notes.append("Prop: lanterns +1.0.")
			else:
				bonus -= 0.8
				notes.append("Prop: lanterns -0.8 (song is not tender).")
	if is_live:
		var v := clampi(int(plan.get("vocals", 4)), 0, REHEARSAL_POINTS)
		var d := clampi(int(plan.get("dance", 3)), 0, REHEARSAL_POINTS - v)
		var s := clampi(int(plan.get("staging", 3)), 0, REHEARSAL_POINTS - v - d)
		var split := 0.08 * float(v) + 0.05 * float(d) + 0.05 * float(s)
		bonus += split
		notes.append("Rehearsal split (vocals %d / dance %d / staging %d): +%.1f." % [v, d, s, split])
		match String(plan.get("risk", "safe")):
			"bold":
				if _stat(player, "vocal") >= 62.0:
					bonus += 1.0
					notes.append("Bold arrangement: +1.0.")
				else:
					bonus -= 1.2
					notes.append("Bold arrangement: -1.2 (vocal under 62).")
			"gamble":
				if fans >= 5000:
					bonus += 1.6
					notes.append("Crowd gamble: +1.6.")
				else:
					bonus -= 1.5
					notes.append("Crowd gamble: -1.5 (needs 5 000+ fans).")
			_:
				bonus += 0.3
				notes.append("Safe setlist: +0.3.")
		var adv: Dictionary = ctx.get("advice", {})
		var advice_ok := not adv.is_empty() and int(adv.get("day", -99)) >= int(ctx.get("day", 0)) - 2
		if advice_ok and not bool(ctx.get("is_audition", false)):
			bonus += 0.8
			notes.append("Mentor/advice note used: \"%s\" +0.8." % String(adv.get("text", "")).substr(0, 60))
		elif not adv.is_empty() and int(adv.get("day", -99)) < int(ctx.get("day", 0)) - 2:
			notes.append("Old advice expired. Ask again closer to the show.")
	bonus += clampf(float(ctx.get("style_bonus", 0.0)), 0.0, 0.8)
	var total := clampf(bonus, -2.5, 4.5)
	return {"bonus": snappedf(total, 0.01), "notes": notes, "arrangement": arrangement}


static func apply_to_perf(state: GameState, event: Dictionary, perf: Dictionary, song: Dictionary) -> Dictionary:
	# Adds the stage-plan bonus to a player performance, once per event.
	if perf.is_empty() or song.is_empty():
		return {}
	var ev_kind := String(event.get("kind", ""))
	var is_singoff := bool(perf.get("singoff", false))
	var plans: Dictionary = state.season.get("stage_plan", {})
	var plan: Dictionary = plans.get(String(event.id), {})
	var is_live := ev_kind in ["live", "finale_theme", "finale"]
	var ctx := {
		"player": state.player, "song": song, "energy": float(state.player.get("energy", 100.0)),
		"likeability": int(state.player.get("likeability", 50)), "fans": int(state.player.get("fans", 0)),
		"is_live": is_live, "is_audition": ev_kind.begins_with("audition"), "is_singoff": is_singoff,
		"advice": state.flags.get("advice", {}), "day": state.day, "style_bonus": DLCGame.style_bonus(state),
	}
	if plan.is_empty():
		plan = default_plan(String(perf.get("arrangement", "Band")))
		plan["harmony"] = "none"
		plan["crowd"] = "none"
		plan["camera"] = "none"
		plan["props"] = "none"
		plan["risk"] = "safe"
		plan["vocals"] = 4
		plan["dance"] = 3
		plan["staging"] = 3
	var ev := evaluate(plan, ctx)
	if not (state.season.get("stage_result", null) is Dictionary):
		state.season["stage_result"] = {}
	state.season["stage_result"][String(event.id)] = ev
	if not is_singoff:
		perf["total"] = clampf(float(perf.get("total", 50.0)) + float(ev.bonus), 0.0, 100.0)
		perf["stage_bonus"] = float(ev.bonus)
		perf["stage_notes"] = ev.notes
	return ev
