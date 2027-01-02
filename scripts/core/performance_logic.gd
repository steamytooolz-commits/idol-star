class_name PerformanceLogic
extends RefCounted
## Pure scoring and timeline rules for the performance minigame.
## The screen collects skill metrics; stats, key fit, energy, burnout, voice health
## and preparation turn those metrics into a performance score.

const DIM_LABELS := {"pitch": "pitch", "timing": "timing", "breath": "breath control", "dance": "footwork", "emotion": "emotion"}


static func key_fit(song: Dictionary, shift: int, voice_type: String) -> float:
	var lo := float(song.low) + float(shift)
	var hi := float(song.high) + float(shift)
	var vr: Array = WorldData.VOICE_TYPES.get(voice_type, [53, 74])
	var vlo := float(vr[0])
	var vhi := float(vr[1])
	var overlap := maxf(0.0, minf(hi, vhi) - maxf(lo, vlo))
	var overlap_ratio := overlap / maxf(1.0, hi - lo)
	var center_bonus := clampf(1.0 - absf((lo + hi) * 0.5 - (vlo + vhi) * 0.5) / 18.0, 0.0, 1.0)
	return clampf(0.6 * overlap_ratio + 0.4 * center_bonus, 0.0, 1.0)


static func best_shift(song: Dictionary, voice_type: String) -> int:
	var best := 0
	var best_fit := -1.0
	for sh in range(-4, 5):
		var f := key_fit(song, sh, voice_type)
		if f > best_fit:
			best_fit = f
			best = sh
	return best


static func empty_metrics() -> Dictionary:
	return {"pitch_hits": 0, "pitch_total": 0, "timing_points": 0.0, "combo_max": 0, "breath_good": 0, "breath_total": 0, "dance_hits": 0, "dance_total": 0, "emotion_match": false, "emotion_choice": ""}


static func perfect_metrics(metrics: Dictionary) -> Dictionary:
	var m: Dictionary = metrics.duplicate(true)
	m.pitch_hits = int(m.pitch_total)
	m.timing_points = float(m.pitch_total)
	m.combo_max = int(m.pitch_total)
	m.breath_good = int(m.breath_total)
	m.dance_hits = int(m.dance_total)
	m.emotion_match = true
	if m.has("pitch_acc") or m.has("stage_acc"):
		m["pitch_acc"] = 1.0
		m["timing_acc"] = 1.0
		m["breath_acc"] = 1.0
		m["stage_acc"] = 1.0
		m["crowd_acc"] = 1.0
	return m


static func compute_score(metrics: Dictionary, ctx: Dictionary) -> Dictionary:
	var total_notes := maxi(1, int(metrics.get("pitch_total", 0)))
	var pitch_acc := clampf(float(metrics.get("pitch_hits", 0)) / float(total_notes), 0.0, 1.0)
	if metrics.has("pitch_acc"):
		pitch_acc = clampf(float(metrics.pitch_acc), 0.0, 1.0)
	var timing_acc := clampf(float(metrics.get("timing_points", 0.0)) / float(total_notes), 0.0, 1.0)
	if metrics.has("timing_acc"):
		timing_acc = clampf(float(metrics.timing_acc), 0.0, 1.0)
	var combo_factor := clampf(float(metrics.get("combo_max", 0)) / 12.0, 0.0, 1.0)
	var breath_acc := 1.0 if int(metrics.get("breath_total", 0)) == 0 else clampf(float(metrics.get("breath_good", 0)) / float(metrics.breath_total), 0.0, 1.0)
	if metrics.has("breath_acc"):
		breath_acc = clampf(float(metrics.breath_acc), 0.0, 1.0)
	var dance_acc := 1.0 if int(metrics.get("dance_total", 0)) == 0 else clampf(float(metrics.get("dance_hits", 0)) / float(metrics.dance_total), 0.0, 1.0)
	var stage_acc := dance_acc
	if metrics.has("stage_acc"):
		stage_acc = clampf(float(metrics.stage_acc), 0.0, 1.0)
	var crowd_acc := 0.0
	if metrics.has("crowd_acc"):
		crowd_acc = clampf(float(metrics.crowd_acc), 0.0, 1.0)
	# Stage presence blends the cue/special score with crowd energy when the
	# new pitch-lane metrics are present. Old metrics keep the dance score.
	if metrics.has("stage_acc") and metrics.has("crowd_acc"):
		dance_acc = clampf(0.7 * stage_acc + 0.3 * crowd_acc, 0.0, 1.0)
	else:
		crowd_acc = stage_acc
	var stats: Dictionary = ctx.get("stats", {})
	var charisma := float(stats.get("charisma", 50.0))
	var emotion_acc := 1.0 if bool(metrics.get("emotion_match", false)) else clampf(0.35 + charisma * 0.004, 0.35, 0.65)
	var skill := 100.0 * (0.34 * pitch_acc + 0.22 * timing_acc + 0.14 * breath_acc + 0.10 * dance_acc + 0.10 * emotion_acc + 0.10 * combo_factor)

	var stat_weight := 0.36 * float(stats.get("vocal", 50.0)) + 0.20 * float(stats.get("breath", 50.0)) + 0.14 * float(stats.get("dance", 50.0)) + 0.16 * charisma + 0.14 * float(stats.get("nerve", 50.0))
	var stat_factor := clampf(0.72 + 0.0048 * stat_weight, 0.72, 1.20)
	var song: Dictionary = ctx.get("song", {"diff": 3})
	var fit := clampf(float(ctx.get("key_fit", 0.7)), 0.0, 1.0)
	var fit_factor := 0.80 + 0.20 * fit
	var diff := float(song.get("diff", 3))
	var diff_factor := 0.94 + 0.03 * diff
	var energy := clampf(float(ctx.get("energy", 100.0)), 0.0, 100.0)
	var energy_factor := 0.82 + 0.18 * (energy / 100.0)
	var burnout := clampf(float(ctx.get("burnout", 0.0)), 0.0, 100.0)
	var burnout_factor := 1.0 - 0.15 * (burnout / 100.0)
	var voice_lost := int(ctx.get("voice_lost_days", 0)) > 0 or bool(ctx.get("voice_lost", false))
	var voice_factor := 0.62 if voice_lost else 1.0
	var prof := clampf(float(ctx.get("genre_prof", 0.5)), 0.0, 1.0)
	var genre_factor := 0.94 + 0.12 * prof
	var glitch_factor := 0.96 if bool(ctx.get("backing_glitch", false)) else 1.0

	var base := skill * stat_factor * fit_factor * diff_factor * energy_factor * burnout_factor * voice_factor * genre_factor * glitch_factor
	var arrangement := String(ctx.get("arrangement", "Band"))
	var arrangement_bonus := 0.0
	if arrangement == "Stripped":
		arrangement_bonus = 2.0 if float(stats.get("vocal", 50.0)) >= 65.0 else -1.5
	elif arrangement == "Full Stage":
		arrangement_bonus = 2.5 if (float(stats.get("dance", 50.0)) >= 65.0 and energy >= 50.0) else -2.0
	else:
		arrangement_bonus = 1.0
	var partner_mod := float(ctx.get("partner_mod", 0.0)) if not bool(ctx.get("is_singoff", false)) else 0.0
	var theme_bonus := 0.0
	if ctx.has("theme_fit"):
		theme_bonus = 2.0 if bool(ctx.theme_fit) else -1.5
	var additive := clampf(float(ctx.get("rehearsal_bonus", 0.0)), 0.0, 12.0) + partner_mod + clampf(float(ctx.get("mentor_bonus", 0.0)), 0.0, 8.0) + arrangement_bonus + theme_bonus
	var total := clampf(base + additive, 0.0, 100.0)
	return {
		"total": total, "skill": skill, "base": base, "additive": additive,
		"components": {"pitch": pitch_acc, "timing": timing_acc, "breath": breath_acc, "crowd": crowd_acc, "stage": stage_acc, "dance": dance_acc, "emotion": emotion_acc},
		"breakdown": {"pitch": pitch_acc, "timing": timing_acc, "breath": breath_acc, "crowd": crowd_acc, "stage": stage_acc},
		"pitch": pitch_acc, "timing": timing_acc, "breath": breath_acc, "dance": dance_acc, "emotion": emotion_acc,
		"crowd": crowd_acc, "stage": stage_acc,
		"stat_factor": stat_factor, "fit_factor": fit_factor, "energy_factor": energy_factor, "burnout_factor": burnout_factor,
		"voice_factor": voice_factor, "genre_factor": genre_factor, "glitch_factor": glitch_factor, "arrangement_bonus": arrangement_bonus,
	}


static func _dim_phrase(dim: String, val: float, strong: bool) -> String:
	match dim:
		"pitch":
			return "your pitch sat dead centre on the big notes" if strong else "the pitch drifted off the note on the high lines"
		"timing":
			return "you landed every entry on the beat" if strong else "you rushed the entries and lost the groove"
		"breath":
			return "your breath carried the long phrase to the end" if strong else "your breath ran out before the phrase did"
		"dance":
			return "your footwork owned that stage" if strong else "your footwork stayed in first gear"
		_:
			return "you told the truth with every line" if strong else "the emotion stayed behind the microphone"


static func judge_eval(judge: Dictionary, perf: Dictionary, player: Dictionary, song: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	var total := float(perf.get("total", 50.0))
	var comps: Dictionary = perf.get("components", {"pitch": 0.5, "timing": 0.5, "breath": 0.5, "dance": 0.5, "emotion": 0.5})
	var tastes: Dictionary = judge.get("tastes", {})
	var taste := float(tastes.get(song.get("genre", "Pop"), 0.0))
	var harsh := float(judge.get("harshness", 0.5))
	var focus := String(judge.get("focus", "pitch"))
	var mood := float(judge.get("mood", 1.0))
	var score := total
	score += taste * 2.2
	score += (float(comps.get(focus, 0.6)) - 0.75) * 10.0
	score += (0.5 - harsh) * 8.0
	score += (mood - 1.0) * 25.0
	var cid := String(ctx.get("contestant_id", "player"))
	if judge.get("favorites", {}).get(cid, false):
		score += 4.0
	if String(judge.get("voice_pref", "")) == String(player.get("voice_type", "")):
		score += 2.0
	if String(judge.get("region_pref", "")) == String(player.get("region", "")):
		score += 2.0
	if String(judge.get("role", "judge")) != "producer":
		score += clampf(float(judge.get("affinity_player", 0.0)) / 25.0, -3.0, 3.0)
	score = clampf(score, 0.0, 100.0)
	var threshold := 52.0 + harsh * 20.0
	return {"score": score, "round_score": int(round(score / 10.0)), "yes": score >= threshold, "threshold": threshold, "taste": taste, "focus": focus}


static func critique(judge: Dictionary, perf: Dictionary, song: Dictionary, player: Dictionary, ctx: Dictionary = {}) -> String:
	var comps: Dictionary = perf.get("components", {"pitch": 0.5, "timing": 0.5, "breath": 0.5, "dance": 0.5, "emotion": 0.5})
	var strongest := "pitch"
	var weakest := "pitch"
	for k in ["pitch", "timing", "breath", "dance", "emotion"]:
		if float(comps[k]) > float(comps[strongest]):
			strongest = k
		if float(comps[k]) < float(comps[weakest]):
			weakest = k
	var ev := judge_eval(judge, perf, player, song, ctx)
	var s := float(ev.score)
	var lead := "That was not ready."
	if s >= 80.0:
		lead = "That was a moment."
	elif s >= 67.0:
		lead = "That was strong."
	elif s >= 55.0:
		lead = "There is something real here."
	var body := "%s, %s, but %s." % [lead, _dim_phrase(strongest, float(comps[strongest]), true), _dim_phrase(weakest, float(comps[weakest]), false)]
	var genre := String(song.get("genre", "Pop"))
	var bias_bits: Array = []
	if float(ev.taste) >= 2.0:
		bias_bits.append("And %s is my kind of record." % genre)
	elif float(ev.taste) <= -2.0:
		bias_bits.append("%s is not my lane, and that cost you." % genre)
	if bool(judge.get("favorites", {}).get(String(ctx.get("contestant_id", "player")), false)):
		bias_bits.append("You are one of mine, so I judge you harder.")
	if String(judge.get("role", "judge")) != "producer":
		var aff := float(judge.get("affinity_player", 0.0))
		if aff <= -15.0:
			bias_bits.append("I remember how you carried yourself, and I do not forget.")
		elif aff >= 15.0:
			bias_bits.append("I am rooting for you.")
		if String(judge.get("region_pref", "")) == String(player.get("region", "")):
			bias_bits.append("The home crowd will remember this one.")
	if String(judge.get("role", "judge")) == "producer":
		bias_bits.append("I am thinking about running order and rehearsal time.")
	if bool(ctx.get("stole_song", false)):
		bias_bits.append("And we all know whose song this was.")
	var out := body
	if not bias_bits.is_empty():
		out += " " + String(bias_bits[0])
	if bias_bits.size() > 1 and s >= 55.0:
		out += " " + String(bias_bits[1])
	if not bool(ev.yes) and s < 55.0:
		out += " It is a no from me."
	return out


static func verdict_label(score: float) -> String:
	if score >= 92.0:
		return "Legendary"
	if score >= 82.0:
		return "Standing ovation"
	if score >= 70.0:
		return "Strong"
	if score >= 58.0:
		return "Uneven"
	if score >= 45.0:
		return "Rough"
	return "Off-key"


static func build_timeline(song: Dictionary, r: RandomNumberGenerator, backing_glitch: bool = false) -> Dictionary:
	var duration := SongLibrary.duration_for(song)
	var difficulty := int(song.get("diff", 3))
	var beat := clampf(60.0 / float(song.get("bpm", 100)) * 2.0, 0.50, 1.15)
	var notes: Array = []
	var events: Array = []
	var t := 3.2
	var end_t := duration - 2.2
	var slot := 0
	var lane := 1
	var note_id := 0
	while t < end_t:
		if slot > 0 and slot % 9 == 5:
			events.append({"type": "breath", "t": t, "window_start": t + 0.95, "window_end": t + 1.35, "end": t + 1.65})
			t += 2.0
			slot += 1
			continue
		if slot > 0 and slot % 14 == 8:
			var dirs_n := 3 + (1 if difficulty >= 4 else 0) + (1 if difficulty >= 5 else 0)
			var dirs: Array = []
			for i in range(dirs_n):
				dirs.append(r.randi_range(0, 3))
			events.append({"type": "dance", "t": t, "end": t + 2.0, "dirs": dirs})
			t += 2.35
			slot += 1
			continue
		if slot % 2 == 0:
			var jump := 1 if r.randf() < (0.35 + 0.1 * float(difficulty)) else 0
			lane = clampi(lane + r.randi_range(-jump, jump), 0, 2)
			notes.append({"id": note_id, "t": t, "lane": lane, "pts": 0.0, "done": false, "late_missed": false})
			note_id += 1
		t += beat
		slot += 1
	var glitch := {}
	if backing_glitch:
		var mid := duration * 0.5
		glitch = {"start": mid - 2.0, "end": mid + 2.0}
	return {"duration": duration, "notes": notes, "events": events, "glitch": glitch, "beat": beat, "diff": difficulty}
