class_name Calendar
extends RefCounted
## Season calendar rules. Days are absolute world days. Offsets are from audition day.

const EVENT_DEFS := [
	{"id": "audition_producers", "kind": "audition_producers", "offset": 0, "elim": 0},
	{"id": "audition_judges", "kind": "audition_judges", "offset": 1, "elim": 4},
	{"id": "solo", "kind": "solo", "offset": 2, "elim": 8},
	{"id": "group", "kind": "group", "offset": 3, "elim": 4},
	{"id": "genre", "kind": "genre", "offset": 4, "elim": 4},
	{"id": "showcase", "kind": "showcase", "offset": 5, "elim": 10},
	{"id": "live_1", "kind": "live", "offset": 7, "elim": 0, "live": 1},
	{"id": "results_1", "kind": "results", "offset": 8, "elim": 2, "live": 1},
	{"id": "live_2", "kind": "live", "offset": 10, "elim": 0, "live": 2},
	{"id": "results_2", "kind": "results", "offset": 11, "elim": 2, "live": 2},
	{"id": "live_3", "kind": "live", "offset": 13, "elim": 0, "live": 3},
	{"id": "results_3", "kind": "results", "offset": 14, "elim": 1, "live": 3},
	{"id": "finale_theme", "kind": "finale_theme", "offset": 16, "elim": 0},
	{"id": "finale", "kind": "finale", "offset": 17, "elim": 0},
]
const EVENT_ICONS := {
	"audition_producers": "MIC", "audition_judges": "MIC", "solo": "SOLO", "group": "DUO", "genre": "GENRE",
	"showcase": "TOP 20", "live": "LIVE", "results": "VOTE", "finale_theme": "FINAL", "finale": "CROWN",
}


static func build_schedule(start_day: int, themes: Array, city: String, host_name: String = "") -> Array:
	var out: Array = []
	var live_themes: Array = []
	for t in themes:
		live_themes.append(t.name)
	for def in EVENT_DEFS:
		var ev: Dictionary = {
			"id": def.id, "kind": def.kind, "day": start_day + int(def.offset),
			"eliminations": int(def.elim), "city": city, "theme": "", "live_index": int(def.get("live", 0)),
			"title": "", "icon": EVENT_ICONS[def.kind], "status": "upcoming",
		}
		match def.kind:
			"audition_producers":
				ev.title = "Auditions: Producers Round"
			"audition_judges":
				ev.title = "Auditions: Judges Round"
			"solo":
				ev.title = "Theatre Week: Solo Night"
			"group":
				ev.title = "Theatre Week: Group Night"
			"genre":
				ev.title = "Theatre Week: Genre Challenge"
				ev.theme = "Genre Challenge"
			"showcase":
				ev.title = "Top 20 Showcase"
			"live":
				var ti := int(def.live) - 1
				ev.theme = live_themes[ti] if ti < live_themes.size() else "Open Night"
				ev.title = "Live Show %d: %s" % [int(def.live), ev.theme]
			"results":
				ev.title = "Results Night %d" % int(def.live)
			"finale_theme":
				var ti2 := 3
				ev.theme = live_themes[ti2] if ti2 < live_themes.size() else "Grand Finale"
				ev.title = "Grand Finale: %s" % ev.theme
			"finale":
				ev.title = "Grand Finale: Coronation"
				ev.theme = "Coronation Song"
		out.append(ev)
	return out


static func event_by_id(schedule: Array, event_id: String) -> Dictionary:
	for ev in schedule:
		if ev.id == event_id:
			return ev
	return {}


static func event_for_day(schedule: Array, day: int) -> Dictionary:
	for ev in schedule:
		if int(ev.day) == day:
			return ev
	return {}


static func next_event(schedule: Array, completed: Array, day: int) -> Dictionary:
	for ev in schedule:
		if ev.id in completed:
			continue
		if int(ev.day) >= day:
			return ev
	return {}


static func next_event_any(schedule: Array, day: int) -> Dictionary:
	for ev in schedule:
		if int(ev.day) >= day:
			return ev
	return {}


static func days_until(schedule: Array, completed: Array, day: int) -> int:
	var ev := next_event(schedule, completed, day)
	if ev.is_empty():
		return -1
	return int(ev.day) - day


static func live_phase_started(schedule: Array, completed: Array) -> bool:
	return "showcase" in completed


static func done_count(schedule: Array, completed: Array) -> int:
	var c := 0
	for ev in schedule:
		if ev.id in completed:
			c += 1
	return c
