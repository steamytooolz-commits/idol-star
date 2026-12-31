class_name NPCMemory
extends RefCounted
## NPC memory: every remembered act changes affinity and can create a rivalry.

const MAX_MEMORY := 36


static func remember(npc: Dictionary, type: String, detail: String, weight: int, day: int, season: int) -> Dictionary:
	var mem: Array = npc.get("memory", [])
	mem.append({"type": type, "detail": detail, "weight": weight, "day": day, "season": season})
	while mem.size() > MAX_MEMORY:
		mem.pop_front()
	npc["memory"] = mem
	npc["affinity_player"] = clampi(int(npc.get("affinity_player", 0)) + weight, -100, 100)
	if not npc.has("traits"):
		npc["traits"] = []
	return npc


static func record(state: Variant, npc_id: String, type: String, detail: String, weight: int = 0) -> bool:
	if not state.npcs.has(npc_id):
		return false
	var npc: Dictionary = state.npcs[npc_id]
	remember(npc, type, detail, weight, state.day, state.season.number)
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
