class_name NPCMemory
extends RefCounted
## NPC memory: every remembered act changes affinity and can create a rivalry.
## Each memory now also carries an importance weight (0..1) and tags. The
## retrieval function ranks memories by importance, recency and relevance to
## the current situation so NPC agents can use the right memory at the right
## time.

const MAX_MEMORY := 48
const KEYWORDS := ["gift", "argue", "apolog", "song", "stage", "praise", "leak", "call", "visit", "judge", "rival", "coach", "mentor", "romance", "reject"]


static func _tags_for(type: String, detail: String, extra: Array = []) -> Array:
	var out: Array = []
	for part in type.split("_"):
		if String(part) != "" and not (String(part) in out):
			out.append(String(part))
	var low := detail.to_lower()
	for kw in KEYWORDS:
		if low.contains(kw) and not (kw in out):
			out.append(kw)
	for t in extra:
		if not (String(t) in out):
			out.append(String(t))
	return out


static func importance_of(entry: Dictionary) -> float:
	if entry.has("importance"):
		return clampf(float(entry.importance), 0.05, 1.0)
	# Old saves: derive importance from the affinity weight.
	return clampf(0.25 + absf(float(entry.get("weight", 0))) * 0.07, 0.1, 1.0)


static func remember(npc: Dictionary, type: String, detail: String, weight: int, day: int, season: int, tags: Array = [], importance: float = -1.0) -> Dictionary:
	var mem: Array = npc.get("memory", [])
	var imp := importance
	if imp < 0.0:
		imp = clampf(0.3 + absf(float(weight)) * 0.065, 0.15, 1.0)
	mem.append({"type": type, "detail": detail, "weight": weight, "day": day, "season": season, "importance": snappedf(imp, 0.01), "tags": _tags_for(type, detail, tags)})
	while mem.size() > MAX_MEMORY:
		mem.pop_front()
	npc["memory"] = mem
	npc["affinity_player"] = clampi(int(npc.get("affinity_player", 0)) + weight, -100, 100)
	if not npc.has("traits"):
		npc["traits"] = []
	return npc


static func record(state: Variant, npc_id: String, type: String, detail: String, weight: int = 0, tags: Array = [], importance: float = -1.0) -> bool:
	if not state.npcs.has(npc_id):
		return false
	var npc: Dictionary = state.npcs[npc_id]
	remember(npc, type, detail, weight, state.day, state.season.number, tags, importance)
	if weight < 0 and npc.get("role", "") == "contestant":
		if _has_memory_type(npc, "beat_me") or _has_memory_type(npc, "stole_my_song") or _has_memory_type(npc, "shaded_me"):
			var rival_entry := {"npc_id": npc_id, "name": npc.name, "season": state.season.number, "day": state.day, "reason": detail}
			var found := false
			for r in state.legacy.rivalries:
				if r.npc_id == npc_id and int(r.season) == int(state.season.number):
					found = true
					break
			if not found:
				state.legacy.rivalries.append(rival_entry)
	return true


static func _has_memory_type(npc: Dictionary, type: String) -> bool:
	for e in npc.get("memory", []):
		if e.type == type:
			return true
	return false


static func remembers(npc: Dictionary, type: String) -> bool:
	return _has_memory_type(npc, type)


static func last(npc: Dictionary, type: String) -> Dictionary:
	var mem: Array = npc.get("memory", [])
	for i in range(mem.size() - 1, -1, -1):
		if mem[i].type == type:
			return mem[i]
	return {}


static func count(npc: Dictionary) -> int:
	return npc.get("memory", []).size()


static func tags_of(entry: Dictionary) -> Array:
	if entry.has("tags"):
		return entry.tags
	return _tags_for(String(entry.get("type", "")), String(entry.get("detail", "")))


static func relevance(entry: Dictionary, context: Dictionary) -> float:
	var ctx_tags: Array = []
	for t in context.get("tags", []):
		ctx_tags.append(String(t).to_lower())
	var text := String(context.get("text", "")).to_lower()
	var hit := 0.0
	var total := float(maxi(1, ctx_tags.size()))
	var etags: Array = tags_of(entry)
	for t in ctx_tags:
		if t in etags:
			hit += 1.0
		elif text != "" and (text.contains(t) or String(entry.get("detail", "")).to_lower().contains(t)):
			hit += 0.5
	var detail_low := String(entry.get("detail", "")).to_lower()
	for t in ctx_tags:
		if detail_low.contains(t):
			hit += 0.25
	return clampf(hit / total, 0.0, 1.0)


static func score_entry(entry: Dictionary, context: Dictionary) -> float:
	var now_day := int(context.get("day", 0))
	var now_season := int(context.get("season", 0))
	var age := 0.0
	if now_day > 0:
		age = float(maxi(0, (now_season - int(entry.get("season", now_season))) * 60 + now_day - int(entry.get("day", now_day))))
	elif context.has("age_days"):
		age = float(context.age_days)
	var recency := exp(-age / 30.0)
	return importance_of(entry) * 0.5 + recency * 0.2 + relevance(entry, context) * 0.3


static func recall(npc: Dictionary, context: Dictionary, limit: int = 3) -> Array:
	# Retrieval by relevance: importance + recency + tag/keyword overlap.
	var mem: Array = npc.get("memory", [])
	var scored: Array = []
	for i in range(mem.size()):
		var e: Dictionary = mem[i]
		scored.append({"i": i, "s": score_entry(e, context)})
	scored.sort_custom(func(a, b):
		if absf(float(a.s) - float(b.s)) < 0.00001:
			return int(a.i) > int(b.i)
		return float(a.s) > float(b.s))
	var out: Array = []
	for j in range(mini(limit, scored.size())):
		var e2: Dictionary = mem[int(scored[j].i)]
		out.append({"entry": e2, "score": float(scored[j].s)})
	return out


static func recall_best(npc: Dictionary, context: Dictionary) -> Dictionary:
	var r := recall(npc, context, 1)
	if r.is_empty():
		return {}
	return r[0].entry


static func recall_text(npc: Dictionary, context: Dictionary, limit: int = 2) -> Array:
	var out: Array = []
	for r in recall(npc, context, limit):
		out.append(String(r.entry.detail))
	return out


static func summary(npc: Dictionary, n: int = 3) -> Array:
	var out: Array = []
	var mem: Array = npc.get("memory", [])
	var start := maxi(0, mem.size() - n)
	for i in range(mem.size() - 1, start - 1, -1):
		out.append("%s (S%d, day %d)" % [mem[i].detail, int(mem[i].season), int(mem[i].day)])
	return out


static func affinity_label(v: int) -> String:
	if v >= 45:
		return "Champion"
	if v >= 15:
		return "Friendly"
	if v > -15:
		return "Neutral"
	if v > -45:
		return "Wary"
	return "Nemesis"
