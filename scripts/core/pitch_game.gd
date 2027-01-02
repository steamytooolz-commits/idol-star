class_name PitchGame
extends RefCounted
## Pure rules for the stage performance minigame: scrolling pitch lane, rhythm
## beats, breath holds, stage presence cues, sweet-spot specials and crowd
## energy. The screen only feeds time and input; every score rule lives here so
## headless tests can drive it directly.
##
## Timing rule: callers pass song time in seconds. The screen derives song time
## from the monotonic clock (Time.get_ticks_usec), so a slow frame can never
## push the chart out of sync.

const DIMS := ["pitch", "timing", "breath", "crowd", "stage"]
const DIM_LABELS := {"pitch": "Pitch", "timing": "Timing", "breath": "Breath", "crowd": "Crowd", "stage": "Stage"}
const ROUND_SCALE := {
	"audition_producers": 0.78, "audition_judges": 0.86, "solo": 0.94, "group": 0.96,
	"genre": 1.0, "showcase": 1.04, "live": 1.14, "results": 1.0, "singoff": 1.26,
	"finale_theme": 1.2, "finale": 1.3, "four_chairs": 1.04,
}
const PERFECT_WINDOW := 0.065
const GREAT_WINDOW := 0.115
const GOOD_WINDOW := 0.19
const CUE_GOOD_WINDOW := 0.5
const CUE_PERFECT_WINDOW := 0.2
const BASE_TOL := 0.105


static func round_scale(round_kind: String) -> float:
	return float(ROUND_SCALE.get(round_kind, 1.0))


static func combo_multiplier(combo: int) -> float:
	return clampf(1.0 + floorf(float(maxi(0, combo)) / 10.0) * 0.5, 1.0, 4.0)


static func _def(plan: Dictionary, key: String, fallback: String = "none") -> String:
	return String(plan.get(key, fallback))


# ------------------------------------------------------------------ chart

static func build_chart(song: Dictionary, round_kind: String, r: RandomNumberGenerator, opts: Dictionary = {}) -> Dictionary:
	var difficulty := clampi(int(song.get("diff", 3)), 1, 5)
	var scale := round_scale(round_kind)
	var ed := clampf(float(difficulty) * scale, 1.0, 6.4)
	var bpm := float(song.get("bpm", 100))
	var beat := clampf(60.0 / maxf(40.0, bpm) * 2.0, 0.5, 1.15)
	var duration := SongLibrary.duration_for(song)
	var plan: Dictionary = opts.get("plan", {})
	var mods: Array = []
	var tol := clampf(BASE_TOL - 0.008 * ed, 0.055, 0.105)
	var approach := clampf(1.7 / clampf(float(opts.get("note_speed", 1.0)), 0.6, 1.6), 0.95, 2.5)
	var crowd_gain := 1.0
	var sweet_bonus := 1.0
	var sustain_scale := 1.0
	var note_stride := 1 if ed >= 4.2 else (2 if ed >= 2.2 else 3)
	var beat_stride := 4 if ed < 2.0 else (3 if ed < 3.5 else 2)
	var breath_every := 17 if ed < 2.6 else 13
	var cue_every := 13 if ed < 2.6 else 10
	var adlib_every := 16 if ed < 2.8 else 11
	# Stage plan acts as a modifier layer on the chart.
	var arrangement := _def(plan, "arrangement", "Band")
	var harmony := _def(plan, "harmony", "none")
	var crowd := _def(plan, "crowd", "none")
	var camera := _def(plan, "camera", "none")
	var props := _def(plan, "props", "none")
	var risk := _def(plan, "risk", "safe")
	if arrangement == "Stripped" or arrangement == "Acoustic":
		sustain_scale = 1.18
		beat_stride += 1
		mods.append("%s: longer sustains, fewer rhythm taps" % arrangement)
	elif arrangement == "Full Stage":
		cue_every = maxi(7, cue_every - 2)
		mods.append("Full Stage: more dance and camera cues")
	elif arrangement == "Choir":
		breath_every = maxi(9, breath_every - 2)
		mods.append("Choir: more breath holds, harmony tolerance")
	if harmony == "backing":
		tol *= 1.03
		mods.append("Backing vocals: +3% pitch tolerance")
	elif harmony == "rich":
		tol *= 1.06
		mods.append("Rich harmony: +6% pitch tolerance")
	if crowd != "none":
		crowd_gain *= 1.22
		mods.append("Crowd work: crowd energy builds faster")
	if camera != "none":
		cue_every = maxi(7, cue_every - 2)
		mods.append("Camera plan: extra camera cue")
	if props == "pyro" or props == "confetti":
		cue_every = maxi(7, cue_every - 1)
		mods.append("Props: one more stage cue")
	elif props == "lantern" or props == "mic_stand":
		tol *= 1.02
		mods.append("Props: calmer stage, +2% pitch tolerance")
	if risk == "bold":
		sweet_bonus = 1.25
		adlib_every = maxi(8, adlib_every - 2)
		ed += 0.15
		mods.append("Bold arrangement: more specials, +25% sweet-spot score")
	elif risk == "gamble":
		sweet_bonus = 1.5
		adlib_every = maxi(7, adlib_every - 3)
		ed += 0.3
		mods.append("Crowd gamble: more specials, +50% sweet-spot score")
	var vocals := clampi(int(plan.get("vocals", 4)), 0, 10)
	var dance := clampi(int(plan.get("dance", 3)), 0, 10)
	tol *= 1.0 + 0.006 * float(vocals)
	var cue_tol_bonus := 1.0 + 0.018 * float(dance)
	if not plan.is_empty():
		mods.append("Rehearsal: vocals %d, dance %d, staging %d" % [vocals, dance, int(plan.get("staging", 3))])

	var notes: Array = []
	var beats: Array = []
	var breaths: Array = []
	var cues: Array = []
	var specials: Array = []
	var note_id := 0
	var busy_until := 0.0
	var t := 3.2
	var end_t := duration - 2.2
	var slot := 0
	var pitch_cur := 0.46
	var last_cue := ""
	var cue_cycle := ["camera", "big_note", "dance"]
	var cue_i := 0
	var note_count_for_diff := 0
	while t < end_t:
		if slot > 0 and slot % breath_every == 5:
			var hold_len := clampf(1.12 - 0.07 * float(difficulty), 0.8, 1.08)
			breaths.append({"t": t, "window_start": t + 0.85, "window_end": t + 0.85 + hold_len, "end": t + 1.3 + hold_len, "held": 0.0, "time": 0.0, "done": false, "evaluated": false, "good": false})
			t += 2.0 + hold_len * 0.25
			slot += 1
			continue
		if slot > 0 and slot % cue_every == 7:
			var ctype := String(cue_cycle[cue_i % cue_cycle.size()])
			cue_i += 1
			if ctype == last_cue:
				ctype = String(cue_cycle[cue_i % cue_cycle.size()])
				cue_i += 1
			last_cue = ctype
			var cue_w := (0.55 if ctype == "big_note" else 0.62) * cue_tol_bonus
			cues.append({"type": ctype, "t": t, "hold": cue_w, "end": t + cue_w, "done": false, "result": ""})
			t += 1.5
			slot += 1
			continue
		if (note_stride == 1 or (slot % note_stride == 0)) and t >= busy_until - 0.001:
			var step := r.randf_range(-0.16, 0.16)
			if r.randf() < 0.18:
				step = -step
			pitch_cur = clampf(pitch_cur + step, 0.16, 0.93)
			var high := pitch_cur >= 0.8 and r.randf() < 0.55
			if high:
				pitch_cur = r.randf_range(0.82, 0.94)
			var dur := beat * r.randf_range(0.55, 1.05) * sustain_scale
			busy_until = t + dur + 0.05
			var n := {"id": note_id, "t": t, "dur": dur, "pitch": snappedf(pitch_cur, 0.01), "high": high, "scored": false, "acc": 0.0, "time": 0.0, "hit": false, "excellent": false, "missed": false}
			notes.append(n)
			if high:
				specials.append({"kind": "high", "t": t, "end": t + dur, "pitch": float(n.pitch), "acc": 0.0, "time": 0.0, "done": false, "avg": 0.0})
			if not high and note_count_for_diff > 0 and note_count_for_diff % adlib_every == 0:
				# An ad-lib sits on the melody line: hold the note steady in the
				# sweet spot and it pays big.
				specials.append({"kind": "adlib", "t": t, "end": t + dur, "pitch": float(n.pitch), "acc": 0.0, "time": 0.0, "done": false, "avg": 0.0})
			note_id += 1
			note_count_for_diff += 1
		if slot > 0 and slot % beat_stride == 0:
			beats.append({"t": t, "done": false, "missed": false, "index": beats.size()})
		t += beat
		slot += 1
	# Guarantee every round has at least one special and one of each cue type when long enough.
	var has_camera := false
	var has_dance := false
	var has_big := false
	for c in cues:
		if String(c.type) == "camera":
			has_camera = true
		elif String(c.type) == "dance":
			has_dance = true
		elif String(c.type) == "big_note":
			has_big = true
	if not has_camera:
		cues.append({"type": "camera", "t": minf(8.0, end_t - 3.0), "hold": 0.0, "end": minf(8.0, end_t - 3.0), "done": false, "result": ""})
	if not has_dance:
		cues.append({"type": "dance", "t": minf(14.0, end_t - 2.0), "hold": 0.0, "end": minf(14.0, end_t - 2.0), "done": false, "result": ""})
	if not has_big:
		cues.append({"type": "big_note", "t": minf(20.0, end_t - 1.5), "hold": 0.55, "end": minf(20.0, end_t - 1.5) + 0.55, "done": false, "result": ""})
	if specials.is_empty() and not notes.is_empty():
		var mid: Dictionary = notes[notes.size() / 2]
		specials.append({"kind": "adlib", "t": float(mid.t), "end": float(mid.t) + 0.9, "pitch": float(mid.pitch), "acc": 0.0, "time": 0.0, "done": false, "avg": 0.0})
	cues.sort_custom(func(a, b): return float(a.t) < float(b.t))
	specials.sort_custom(func(a, b): return float(a.t) < float(b.t))
	beats.sort_custom(func(a, b): return float(a.t) < float(b.t))
	var glitch := {}
	if bool(opts.get("backing_glitch", false)):
		var mid_t := duration * 0.5
		glitch = {"start": mid_t - 2.0, "end": mid_t + 2.0}
		mods.append("Backing track failure: keep your pitch through the gap")
	return {
		"song_id": String(opts.get("song_id", song.get("id", ""))), "round": round_kind, "duration": duration, "bpm": bpm,
		"diff": difficulty, "eff_diff": ed, "beat": beat, "approach": approach, "pitch_tol": tol,
		"notes": notes, "beats": beats, "breaths": breaths, "cues": cues, "specials": specials, "glitch": glitch,
		"crowd_gain": crowd_gain, "sweet_bonus": sweet_bonus, "mods": mods, "plan": plan.duplicate(true),
		"legend": {"notes": notes.size(), "beats": beats.size(), "breaths": breaths.size(), "cues": cues.size(), "specials": specials.size()},
	}


# ------------------------------------------------------------------ run state

static func new_run(chart: Dictionary) -> Dictionary:
	var dance_total := 0
	for c in chart.get("cues", []):
		if String(c.type) == "dance":
			dance_total += 1
	return {
		"pitch_sum": 0.0, "pitch_time": 0.0, "pitch_hits": 0, "pitch_total": chart.notes.size(), "pitch_excellent": 0,
		"timing_points": 0.0, "timing_hits": 0, "timing_excellent": 0, "timing_total": chart.beats.size(), "timing_missed": 0,
		"breath_good": 0, "breath_total": chart.breaths.size(),
		"stage_hits": 0, "stage_excellent": 0, "stage_total": chart.cues.size(),
		"dance_hits": 0, "dance_total": dance_total,
		"sweet_hits": 0, "sweet_total": chart.specials.size(), "sweet_points": 0.0,
		"crowd": 35.0, "crowd_sum": 0.0, "crowd_time": 0.0,
		"combo": 0, "combo_max": 0, "max_multiplier": 1.0, "misses": 0,
		"last_result": "", "last_result_time": -99.0, "judgments": {"perfect": 0, "great": 0, "good": 0, "miss": 0},
	}


static func _add_combo(run: Dictionary, n: int = 1) -> void:
	run.combo = int(run.combo) + n
	run.combo_max = maxi(int(run.combo_max), int(run.combo))
	run.max_multiplier = maxf(float(run.max_multiplier), combo_multiplier(int(run.combo)))


static func _break_combo(run: Dictionary) -> void:
	run.combo = 0


static func _crowd_add(run: Dictionary, chart: Dictionary, amount: float) -> void:
	var gain := 1.0
	if amount > 0.0:
		gain = float(chart.get("crowd_gain", 1.0))
	run.crowd = clampf(float(run.crowd) + amount * gain, 0.0, 100.0)


static func _set_result(run: Dictionary, text: String, t: float) -> void:
	run.last_result = text
	run.last_result_time = t
	run.judgments[text] = int(run.judgments.get(text, 0)) + 1


# ------------------------------------------------------------------ pitch lane

static func tick_pitch(run: Dictionary, chart: Dictionary, t: float, dt: float, player_pitch: float, active: bool) -> void:
	var tol := float(chart.pitch_tol)
	for n in chart.notes:
		if bool(n.scored):
			continue
		var nt := float(n.t)
		if t < nt:
			break
		var end_t := nt + float(n.dur)
		if t <= end_t:
			var err := absf(player_pitch - float(n.pitch)) if active else 1.0
			var acc := clampf(1.0 - (err / tol) * (err / tol), 0.0, 1.0) if active else 0.0
			n["acc"] = float(n.acc) + acc * dt
			n["time"] = float(n.time) + dt
			run.pitch_sum = float(run.pitch_sum) + acc * dt
			run.pitch_time = float(run.pitch_time) + dt
		else:
			n["scored"] = true
			var avg := float(n.acc) / maxf(0.001, float(n.time))
			n["avg"] = avg
			if avg >= 0.5:
				n["hit"] = true
				run.pitch_hits = int(run.pitch_hits) + 1
				_add_combo(run, 1)
				if avg >= 0.85:
					n["excellent"] = true
					run.pitch_excellent = int(run.pitch_excellent) + 1
					_add_combo(run, 1)
					_crowd_add(run, chart, 3.5)
					_set_result(run, "perfect", t)
				else:
					_crowd_add(run, chart, 1.8)
					_set_result(run, "good", t)
			else:
				n["missed"] = true
				run.misses = int(run.misses) + 1
				_break_combo(run)
				_crowd_add(run, chart, -2.5)
				_set_result(run, "miss", t)


# ------------------------------------------------------------------ rhythm beats

static func tap_beat(run: Dictionary, chart: Dictionary, t: float) -> Dictionary:
	var best_i := -1
	var best_dt := GOOD_WINDOW + 0.001
	var beats: Array = chart.beats
	for i in range(beats.size()):
		var b: Dictionary = beats[i]
		if bool(b.done):
			continue
		var dt := absf(float(b.t) - t)
		if dt <= best_dt:
			best_dt = dt
			best_i = i
	if best_i < 0:
		run.misses = int(run.misses) + 1
		_break_combo(run)
		_crowd_add(run, chart, -1.5)
		_set_result(run, "miss", t)
		return {"ok": false, "judge": "miss", "pts": 0.0, "dt": 0.0}
	var beat: Dictionary = beats[best_i]
	beat["done"] = true
	run.timing_hits = int(run.timing_hits) + 1
	var pts := 0.45
	var judge := "good"
	if best_dt <= PERFECT_WINDOW:
		pts = 1.0
		judge = "perfect"
		run.timing_excellent = int(run.timing_excellent) + 1
	elif best_dt <= GREAT_WINDOW:
		pts = 0.75
		judge = "great"
	run.timing_points = float(run.timing_points) + pts
	run.judgments[judge] = int(run.judgments.get(judge, 0)) + 1
	run.last_result = judge
	run.last_result_time = t
	_add_combo(run, 1)
	_crowd_add(run, chart, 2.4 * pts)
	return {"ok": true, "judge": judge, "pts": pts, "dt": best_dt}


static func expire_beats(run: Dictionary, chart: Dictionary, t: float) -> void:
	for b in chart.beats:
		if bool(b.done):
			continue
		if t > float(b.t) + GOOD_WINDOW:
			b["done"] = true
			b["missed"] = true
			run.timing_missed = int(run.timing_missed) + 1
			run.misses = int(run.misses) + 1
			_break_combo(run)
			_crowd_add(run, chart, -2.0)
			_set_result(run, "miss", t)


# ------------------------------------------------------------------ breath

static func tick_breaths(run: Dictionary, chart: Dictionary, t: float, dt: float, holding: bool) -> void:
	for b in chart.breaths:
		if bool(b.evaluated):
			continue
		var ws := float(b.window_start)
		var we := float(b.window_end)
		if t >= ws and t <= we and dt > 0.0:
			b["time"] = float(b.time) + dt
			if holding:
				b["held"] = float(b.held) + dt
		if t > we + 0.02:
			b["evaluated"] = true
			b["done"] = true
			var ratio := float(b.held) / maxf(0.001, we - ws)
			b["ratio"] = ratio
			run.breath_total = maxi(int(run.breath_total), 0)
			if ratio >= 0.68:
				b["good"] = true
				run.breath_good = int(run.breath_good) + 1
				_add_combo(run, 1)
				_crowd_add(run, chart, 4.0)
				_set_result(run, "great", t)
			else:
				run.misses = int(run.misses) + 1
				_break_combo(run)
				_crowd_add(run, chart, -3.0)
				_set_result(run, "miss", t)


# ------------------------------------------------------------------ stage cues

static func do_cue(run: Dictionary, chart: Dictionary, kind: String, t: float, holding: bool = false) -> Dictionary:
	var best_i := -1
	var best_dt := 99.0
	var cues: Array = chart.cues
	for i in range(cues.size()):
		var c: Dictionary = cues[i]
		if bool(c.done) or String(c.type) != kind:
			continue
		var center := float(c.t)
		if kind == "big_note":
			center = float(c.t) + float(c.hold) * 0.7
			if not holding:
				continue
		var dt := absf(t - center)
		if kind == "big_note":
			if t < float(c.t) - 0.1 or t > float(c.end) + 0.25:
				continue
		elif t < float(c.t) - 0.14 or t > float(c.t) + CUE_GOOD_WINDOW:
			continue
		if dt <= best_dt:
			best_dt = dt
			best_i = i
	if best_i < 0:
		# A wrong or early cue costs a little combo; holding the big-note
		# button outside its window does nothing.
		if kind != "big_note" or t > float(chart.duration):
			_break_combo(run)
		return {"ok": false, "judge": "miss", "pts": 0.0}
	var cue: Dictionary = cues[best_i]
	cue["done"] = true
	run.stage_hits = int(run.stage_hits) + 1
	if kind == "dance":
		run.dance_hits = int(run.dance_hits) + 1
	var judge := "good"
	var pts := 0.6
	if best_dt <= CUE_PERFECT_WINDOW:
		judge = "perfect"
		pts = 1.0
		run.stage_excellent = int(run.stage_excellent) + 1
	cue["result"] = judge
	run.judgments[judge] = int(run.judgments.get(judge, 0)) + 1
	run.last_result = judge
	run.last_result_time = t
	_add_combo(run, 2)
	_crowd_add(run, chart, 7.0 * pts)
	return {"ok": true, "judge": judge, "pts": pts, "dt": best_dt, "type": kind}


static func expire_cues(run: Dictionary, chart: Dictionary, t: float, holding: bool = false) -> void:
	for c in chart.cues:
		if bool(c.done):
			continue
		if String(c.type) == "big_note":
			if t > float(c.end) + (0.55 if holding else 0.3):
				c["done"] = true
				c["result"] = "miss"
				run.misses = int(run.misses) + 1
				_break_combo(run)
				_crowd_add(run, chart, -2.0)
		elif t > float(c.t) + CUE_GOOD_WINDOW + 0.02:
			c["done"] = true
			c["result"] = "miss"
			run.misses = int(run.misses) + 1
			_break_combo(run)
			_crowd_add(run, chart, -2.0)


# ------------------------------------------------------------------ specials

static func tick_specials(run: Dictionary, chart: Dictionary, t: float, dt: float, player_pitch: float, active: bool) -> void:
	var tol := float(chart.pitch_tol) * 1.3
	for s in chart.specials:
		if bool(s.done):
			continue
		if t < float(s.t):
			break
		var en := float(s.end)
		if t <= en:
			var acc := 0.0
			if active:
				var err := absf(player_pitch - float(s.pitch))
				acc = clampf(1.0 - (err / tol) * (err / tol), 0.0, 1.0)
			s["acc"] = float(s.acc) + acc * dt
			s["time"] = float(s.time) + dt
		else:
			s["done"] = true
			var avg := float(s.acc) / maxf(0.001, float(s.time))
			s["avg"] = avg
			if avg >= 0.55:
				s["hit"] = true
				run.sweet_hits = int(run.sweet_hits) + 1
				run.sweet_points = float(run.sweet_points) + avg * float(chart.get("sweet_bonus", 1.0))
				_add_combo(run, 3)
				_crowd_add(run, chart, 11.0 * avg)
				_set_result(run, "perfect", t)
			else:
				_crowd_add(run, chart, -2.0)


# ------------------------------------------------------------------ per-frame tick

static func tick(run: Dictionary, chart: Dictionary, t: float, dt: float, player_pitch: float = 0.5, pitch_active: bool = false, holding: bool = false, big_note_held: bool = false) -> void:
	if dt > 0.0:
		run.crowd_sum = float(run.crowd_sum) + float(run.crowd) * dt
		run.crowd_time = float(run.crowd_time) + dt
		_crowd_add(run, chart, -0.35 * dt)
	tick_pitch(run, chart, t, dt, player_pitch, pitch_active)
	expire_beats(run, chart, t)
	tick_breaths(run, chart, t, dt, holding)
	if big_note_held:
		do_cue(run, chart, "big_note", t, true)
	expire_cues(run, chart, t, holding)
	tick_specials(run, chart, t, dt, player_pitch, pitch_active)


static func song_time_from_clock(anchor_usec: int, now_usec: int, offset: float = 0.0) -> float:
	return offset + float(now_usec - anchor_usec) / 1000000.0


# ------------------------------------------------------------------ finalize

static func finalize(run: Dictionary, chart: Dictionary) -> Dictionary:
	var notes_n := maxi(1, int(run.pitch_total))
	var track_avg := 0.6
	if float(run.pitch_time) > 0.0:
		track_avg = clampf(float(run.pitch_sum) / float(run.pitch_time), 0.0, 1.0)
	var note_ratio := clampf(float(run.pitch_hits) / float(notes_n), 0.0, 1.0)
	var pitch_acc := clampf(0.7 * track_avg + 0.3 * note_ratio, 0.0, 1.0)
	var timing_acc := 1.0 if int(run.timing_total) == 0 else clampf(float(run.timing_points) / float(run.timing_total), 0.0, 1.0)
	var breath_acc := 1.0 if int(run.breath_total) == 0 else clampf(float(run.breath_good) / float(run.breath_total), 0.0, 1.0)
	var crowd_avg := float(run.crowd)
	if float(run.crowd_time) > 0.0:
		crowd_avg = float(run.crowd_sum) / float(run.crowd_time)
	var crowd_acc := clampf(crowd_avg / 100.0, 0.0, 1.0)
	var stage_total := int(run.stage_total) + int(run.sweet_total)
	var stage_hits := int(run.stage_hits) + int(run.sweet_hits)
	var stage_acc := 1.0 if stage_total == 0 else clampf(float(stage_hits) / float(stage_total), 0.0, 1.0)
	var combo_factor := clampf(float(run.combo_max) / 12.0, 0.0, 1.0)
	return {
		"pitch_acc": pitch_acc, "timing_acc": timing_acc, "breath_acc": breath_acc, "crowd_acc": crowd_acc, "stage_acc": stage_acc,
		"pitch_hits": int(run.pitch_hits), "pitch_total": int(run.pitch_total), "timing_points": float(run.timing_points),
		"combo_max": int(run.combo_max), "breath_good": int(run.breath_good), "breath_total": int(run.breath_total),
		"dance_hits": int(run.stage_hits), "dance_total": int(run.stage_total),
		"pitch_excellent": int(run.pitch_excellent), "timing_excellent": int(run.timing_excellent),
		"stage_excellent": int(run.stage_excellent), "sweet_hits": int(run.sweet_hits), "sweet_total": int(run.sweet_total),
		"sweet_points": float(run.sweet_points), "combo_factor": combo_factor,
		"max_multiplier": float(run.max_multiplier), "crowd_energy": float(run.crowd), "misses": int(run.misses),
		"judgments": run.judgments.duplicate(), "breakdown": {"pitch": pitch_acc, "timing": timing_acc, "breath": breath_acc, "crowd": crowd_acc, "stage": stage_acc},
		"emotion_match": false, "emotion_choice": "",
	}
