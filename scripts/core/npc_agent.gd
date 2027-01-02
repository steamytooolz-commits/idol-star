class_name NPCAgent
extends RefCounted
## On-device NPC agents. Every important NPC gets:
##  - a small goal planner that picks a daily focus from its needs (career,
##    friendship, rivalry, romance, media) and a goal line,
##  - a memory store (NPCMemory) with importance weights and retrieval,
##  - a mood and relationship model in npc.relationship,
##  - a contextual bandit / Q-learning layer over social actions
##    (call, text, visit, defy, praise, leak, apologise, ignore) that learns
##    from outcomes against the player and saves its weights in GameDB.
## No internet is needed. Everything runs in plain code.

const ACTIONS := ["call", "text", "visit", "defy", "praise", "leak", "apologise", "ignore"]
const ACTION_LABELS := {"call": "Call", "text": "Text", "visit": "Visit", "defy": "Defy", "praise": "Praise", "leak": "Leak", "apologise": "Apologise", "ignore": "Hold back"}
const FOCUS_LABELS := {"career": "Career", "friendship": "Friendship", "rivalry": "Rivalry", "romance": "Romance", "media": "Media"}
const ALPHA := 0.35
const GAMMA := 0.55
const EPSILON_MIN := 0.05
const MAX_HISTORY := 24
const DAILY_AGENTS := 4

const GOAL_WORDS := {
	"career": ["win", "crown", "career", "record", "fans", "fame", "stage", "star", "chart", "tour", "label", "brand"],
	"friendship": ["friend", "trust", "family", "team", "together", "home"],
	"rivalry": ["rival", "beat", "enemy", "revenge", "prove", "take down"],
	"romance": ["love", "heart", "romance", "date", "partner"],
	"media": ["media", "press", "headline", "camera", "story", "show", "interview", "screen"],
}


# ------------------------------------------------------------------ agent state

static func agent_key(npc: Dictionary) -> String:
	var kind := String(npc.get("archetype_key", ""))
	if kind == "":
		kind = String(npc.get("role", "npc"))
	return "a_" + kind


static func default_agent() -> Dictionary:
	return {
		"q": {}, "epsilon": 0.3, "updates": 0, "last_action": "", "last_reward": 0.0,
		"last_day": 0, "intent": {}, "history": [], "warmth": 0.0,
	}


static func ensure_agent(npc: Dictionary, db: Dictionary = {}) -> Dictionary:
	if not (npc.get("agent", null) is Dictionary):
		npc["agent"] = default_agent()
	var agent: Dictionary = npc["agent"]
	var def := default_agent()
	for k in def.keys():
		if not agent.has(k):
			agent[k] = def[k]
	if not agent.has("loaded_weights"):
		agent["loaded_weights"] = false
	if not db.is_empty() and not bool(agent.loaded_weights):
		var table: Dictionary = db.get("agents", {})
		var key := agent_key(npc)
		if table.has(key) and table[key] is Dictionary:
			var saved: Dictionary = table[key]
			if saved.get("q", null) is Dictionary:
				agent["q"] = saved.q.duplicate(true)
			agent["epsilon"] = clampf(float(saved.get("epsilon", 0.3)), EPSILON_MIN, 0.5)
			agent["updates"] = int(saved.get("updates", 0))
			agent["warmth"] = float(saved.get("warmth", 0.0))
			agent["loaded_weights"] = true
		else:
			agent.loaded_weights = true
	return agent


static func export_weights(npc: Dictionary) -> Dictionary:
	var agent := ensure_agent(npc)
	return {"q": agent.q.duplicate(true), "epsilon": float(agent.epsilon), "updates": int(agent.updates), "warmth": float(agent.warmth)}


# ------------------------------------------------------------------ relationship mirror

static func _rel(npc: Dictionary) -> Dictionary:
	if not (npc.get("relationship", null) is Dictionary):
		npc["relationship"] = {"score": clampi(int(npc.get("affinity_player", 0)), -100, 100), "mood": 55, "met": 0}
	return npc["relationship"]


static func rel_score(npc: Dictionary) -> int:
	return int(_rel(npc).get("score", npc.get("affinity_player", 0)))


static func rel_mood(npc: Dictionary) -> int:
	return int(_rel(npc).get("mood", 55))


static func _adjust(state: Variant, npc_id: String, npc: Dictionary, delta: int, reason: String) -> void:
	# Same contract as Relationships.adjust, kept local so the agent module
	# stays a leaf with no cyclic class references.
	if delta == 0:
		return
	var r := _rel(npc)
	r["score"] = clampi(int(r.score) + delta, -100, 100)
	npc["affinity_player"] = int(r.score)
	r["mood"] = clampi(int(r.get("mood", 55)) + clampi(delta * 3, -18, 18), 0, 100)
	if delta >= 3 and reason != "":
		NPCMemory.record(state, npc_id, "kindness", reason, delta)
	elif delta <= -3 and reason != "":
		NPCMemory.record(state, npc_id, "conflict", reason, delta)
	npc["affinity_player"] = int(r.score)
	if String(npc.get("role", "")) in ["judge", "producer"]:
		npc["mood"] = clampf(1.0 + float(int(r.score)) / 200.0, 0.82, 1.18)


static func state_key(npc: Dictionary) -> String:
	var sc := rel_score(npc)
	var rel_tier := "neutral"
	if sc < -15:
		rel_tier = "cold"
	elif sc > 25:
		rel_tier = "warm"
	var mood := rel_mood(npc)
	var mood_tier := "mid"
	if mood < 40:
		mood_tier = "low"
	elif mood > 70:
		mood_tier = "high"
	return "%s|%s" % [rel_tier, mood_tier]


# ------------------------------------------------------------------ needs and planner

static func needs_for(state: Variant, npc: Dictionary) -> Dictionary:
	var goal := String(npc.get("goal", "")).to_lower()
	var role := String(npc.get("role", "contestant"))
	var sc := rel_score(npc)
	var r := _rel(npc)
	var needs := {}
	for focus in FOCUS_LABELS.keys():
		var v := 0.2
		for w in GOAL_WORDS[focus]:
			if goal.contains(String(w)):
				v += 0.45
		needs[focus] = v
	needs["friendship"] += clampf(0.25 + float(sc) / 160.0, -0.1, 0.55)
	needs["rivalry"] += (0.45 if sc < -10 else 0.05) + (0.1 if role == "contestant" else 0.0)
	needs["romance"] += (0.75 if int(r.get("romance", 0)) == 1 else (0.2 if sc > 40 else 0.0))
	needs["media"] += (0.25 if role in ["judge", "host", "mentor", "producer"] else 0.05)
	needs["career"] += (0.15 if role == "contestant" else 0.1)
	needs["friendship"] += float(ensure_agent(npc).get("warmth", 0.0)) * 0.3
	for k in needs.keys():
		needs[k] = clampf(float(needs[k]), 0.0, 1.5)
	return needs


static func focus_for(state: Variant, npc: Dictionary, rng: RandomNumberGenerator) -> String:
	var needs := needs_for(state, npc)
	var best := "career"
	var best_v := -1.0
	for k in ["career", "friendship", "rivalry", "romance", "media"]:
		var v := float(needs[k]) * rng.randf_range(0.88, 1.12)
		if v > best_v:
			best_v = v
			best = k
	return best


# ------------------------------------------------------------------ learning

static func q_values(npc: Dictionary, key: String) -> Dictionary:
	var agent := ensure_agent(npc)
	var table: Dictionary = agent.q
	if not table.has(key):
		table[key] = {}
	var row: Dictionary = table[key]
	for a in ACTIONS:
		if not row.has(a):
			row[a] = 0.0
	return row


static func best_action(npc: Dictionary, key: String) -> String:
	var row := q_values(npc, key)
	var best := "ignore"
	var best_v := -999.0
	for a in ACTIONS:
		if float(row[a]) > best_v + 0.000001:
			best_v = float(row[a])
			best = String(a)
	return best


static func choose_action(npc: Dictionary, key: String, rng: RandomNumberGenerator, explore: bool = true) -> String:
	var agent := ensure_agent(npc)
	var eps := float(agent.get("epsilon", 0.3))
	if explore and rng.randf() < eps:
		return String(ACTIONS[rng.randi_range(0, ACTIONS.size() - 1)])
	var row := q_values(npc, key)
	var best := "ignore"
	var best_v := -999.0
	# Small jitter breaks ties so two equal actions do not lock forever.
	for a in ACTIONS:
		var v := float(row[a]) + rng.randf_range(-0.02, 0.02)
		if v > best_v:
			best_v = v
			best = String(a)
	return best


static func learn(npc: Dictionary, key: String, action: String, reward: float, next_key: String = "", alpha: float = ALPHA) -> float:
	var agent := ensure_agent(npc)
	var row := q_values(npc, key)
	var old := float(row[action])
	var future := 0.0
	# Contextual bandit over state keys: bootstrap only when the situation
	# actually changed (a new state key), not within the same state.
	if next_key != "" and next_key != key:
		var next_row := q_values(npc, next_key)
		for a in ACTIONS:
			future = maxf(future, float(next_row[a]))
	var r := clampf(reward, -1.0, 1.0)
	var updated := clampf(old + alpha * (r + GAMMA * future - old), -1.0, 1.0)
	row[action] = updated
	agent["epsilon"] = maxf(EPSILON_MIN, float(agent.get("epsilon", 0.3)) * 0.975)
	agent["updates"] = int(agent.get("updates", 0)) + 1
	agent["warmth"] = clampf(float(agent.get("warmth", 0.0)) + (0.08 if r > 0.2 else (-0.04 if r < -0.2 else 0.0)), -0.5, 1.0)
	return updated


static func reward_for_delta(delta: int) -> float:
	return clampf(float(delta) / 8.0, -1.0, 1.0)


# ------------------------------------------------------------------ plan and execute

static func plan_day(state: Variant, npc: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var focus := focus_for(state, npc, rng)
	var key := state_key(npc)
	var action := choose_action(npc, key, rng, true)
	var reason := "%s need is highest" % String(FOCUS_LABELS.get(focus, focus))
	if focus == "rivalry" and action in ["praise", "visit", "text"]:
		# A rival still prefers an edge when it has learned one.
		pass
	return {"focus": focus, "action": action, "state_key": key, "reason": reason, "npc_id": String(npc.id), "day": int(state.day) if state != null else 0}


static func _phone(state: Variant) -> Dictionary:
	# Small local phone write used by agents (keeps this module a leaf).
	var p: Variant = state.player.get("phone", null)
	if not (p is Dictionary):
		p = {"threads": {}, "emails": [], "voicemail": [], "calls": [], "ringing": [], "active": {}, "pending": [], "next_id": 1, "greeted": true}
		state.player["phone"] = p
	var ph: Dictionary = p
	for k in ["emails", "voicemail", "calls", "ringing", "pending"]:
		if not ph.has(k) or not (ph[k] is Array):
			ph[k] = []
	if not (ph.get("threads", null) is Dictionary):
		ph["threads"] = {}
	if not (ph.get("active", null) is Dictionary):
		ph["active"] = {}
	return ph


static func _phone_sms(state: Variant, npc_id: String, text: String) -> void:
	var ph := _phone(state)
	if not (ph.threads.get(npc_id, null) is Dictionary):
		var nm := String(state.npcs[npc_id].name) if state.npcs.has(npc_id) else "Contact"
		ph.threads[npc_id] = {"npc_id": npc_id, "name": nm, "msgs": []}
	var th: Dictionary = ph.threads[npc_id]
	if not (th.get("msgs", null) is Array):
		th["msgs"] = []
	th.msgs.append({"from": "npc", "text": text, "day": int(state.day), "read": false})
	if th.msgs.size() > 40:
		th["msgs"] = th.msgs.slice(th.msgs.size() - 40)


static func _phone_call(state: Variant, npc_id: String) -> void:
	var ph := _phone(state)
	ph.pending.append({"kind": "call", "due": int(state.day), "npc_id": npc_id, "topic": "check_in"})


static func _remember(state: Variant, npc_id: String, npc: Dictionary, type: String, detail: String, weight: int, tags: Array = [], importance: float = -1.0) -> void:
	NPCMemory.remember(npc, type, detail, weight, int(state.day), int(state.season.get("number", 1)), tags, importance)
	if weight < 0 and String(npc.get("role", "")) == "contestant":
		var seen := false
		for r in state.legacy.rivalries:
			if String(r.npc_id) == npc_id and int(r.season) == int(state.season.get("number", 1)):
				seen = true
				break
		if not seen:
			state.legacy.rivalries.append({"npc_id": npc_id, "name": npc.name, "season": int(state.season.get("number", 1)), "day": int(state.day), "reason": detail})


static func agent_line(state: Variant, npc: Dictionary, rng: RandomNumberGenerator) -> String:
	var sc := rel_score(npc)
	var tone_pool: Array = ["checking in. You good?", "I saw your rehearsal. Keep going.", "Coffee before the show?", "Do not let them rush you on stage."]
	if sc < -15:
		tone_pool = ["We need to talk. Backstage, after soundcheck.", "I heard what happened. We will see.", "Do not mistake my silence for peace."]
	elif sc > 30:
		tone_pool = ["Proud of you. Seriously.", "I saved you a seat in the canteen.", "Whatever you need today, I am here."]
	var line := String(Util.pick(rng, tone_pool))
	# Memory-guided line: reference the most relevant memory when there is one.
	var recalled := NPCMemory.recall_best(npc, {"tags": ["gift", "argue", "stage", "praise", "song"], "day": int(state.day), "season": int(state.season.get("number", 1)), "text": line})
	if not recalled.is_empty() and float(NPCMemory.score_entry(recalled, {"tags": ["gift", "argue", "stage"], "day": int(state.day), "season": int(state.season.get("number", 1))})) > 0.45:
		var d := String(recalled.get("detail", "")).to_lower()
		if d.contains("gift"):
			line += " (And yes, I still have the gift.)"
		elif d.contains("argue") or d.contains("conflict"):
			line += " (We still have that argument to settle.)"
		elif d.contains("beat") or d.contains("stage"):
			line += " (I remember that stage.)"
	return line


static func execute(state: Variant, npc_id: String, plan: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if not state.npcs.has(npc_id):
		return {"ok": false, "action": "", "reward": 0.0, "text": ""}
	var npc: Dictionary = state.npcs[npc_id]
	var agent := ensure_agent(npc)
	var action := String(plan.get("action", "ignore"))
	var focus := String(plan.get("focus", "career"))
	var key := String(plan.get("state_key", state_key(npc)))
	var before := rel_score(npc)
	var accepted := true
	var reward := 0.0
	var text := ""
	match action:
		"call":
			if before < -20:
				accepted = false
				reward = -0.7
				_remember(state, npc_id, npc, "rejected_call", "I called and you turned me away.", 0, ["reject", "call"], 0.65)
				text = "%s called. Nobody picked up." % String(npc.name)
			else:
				_phone_call(state, npc_id)
				reward = 0.45 if before >= 0 else -0.1
				text = "%s will call today." % String(npc.name)
		"text":
			_phone_sms(state, npc_id, agent_line(state, npc, rng))
			accepted = before >= -10
			reward = 0.35 if accepted else -0.25
			text = "%s sent a text." % String(npc.name)
		"visit":
			if before >= 0:
				_adjust(state, npc_id, npc, 1, "%s came by to visit." % String(npc.name))
				reward = 0.6
				text = "%s dropped by to visit." % String(npc.name)
			else:
				accepted = false
				reward = -0.6
				_remember(state, npc_id, npc, "rejected_visit", "I came by and you sent me away.", -1, ["reject", "visit"], 0.55)
				text = "%s came by. You sent them away." % String(npc.name)
		"praise":
			if before >= -50:
				_adjust(state, npc_id, npc, 2, "%s praised you in public." % String(npc.name))
				if String(npc.get("role", "")) in ["contestant", "mentor", "host"]:
					state.add_fans(40)
				reward = 0.5
				text = "%s praised you to the press." % String(npc.name)
			else:
				accepted = false
				reward = -0.2
		"defy":
			if focus == "rivalry" or before < 0:
				_adjust(state, npc_id, npc, -2, "%s took a swipe at you." % String(npc.name))
				_remember(state, npc_id, npc, "shaded_me", "Took a public swipe at me.", -2, ["rival", "defy"], 0.65)
				state.add_headline("%s takes a swipe at %s." % [String(npc.name), String(state.player.name)], "feud")
				reward = 0.55 if focus == "rivalry" else -0.15
				text = "%s took a swipe at you." % String(npc.name)
			else:
				accepted = false
				reward = -0.3
		"leak":
			state.add_headline("A backstage story about %s and %s is going around." % [String(state.player.name), String(npc.name)], "gossip")
			_adjust(state, npc_id, npc, -1, "%s let a story slip to the press." % String(npc.name))
			_remember(state, npc_id, npc, "leaked_story", "Let a story about us slip to the press.", 0, ["leak", "media"], 0.5)
			reward = 0.5 if focus == "media" else -0.1
			text = "%s talked to a gossip column." % String(npc.name)
		"apologise":
			if NPCMemory.remembers(npc, "argued") or NPCMemory.remembers(npc, "conflict") or NPCMemory.remembers(npc, "rejected_visit") or NPCMemory.remembers(npc, "rejected_call") or before < 0:
				_adjust(state, npc_id, npc, 4, "%s reached out to make peace." % String(npc.name))
				for m in npc.get("memory", []):
					if String(m.get("type", "")) in ["argued", "conflict", "rejected_call", "rejected_visit"]:
						m["importance"] = 0.08
				reward = 0.8
				text = "%s reached out to clear the air." % String(npc.name)
			else:
				reward = -0.15
		_:
			reward = 0.0
			text = "%s held back today." % String(npc.name)
	var after := rel_score(npc)
	reward = clampf(reward + clampf(float(after - before) / 10.0, -0.3, 0.3), -1.0, 1.0)
	var next_key := state_key(npc)
	var q_after := learn(npc, key, action, reward, next_key)
	agent["last_action"] = action
	agent["last_reward"] = reward
	agent["last_day"] = int(state.day)
	agent["intent"] = plan
	var hist: Array = agent.get("history", [])
	hist.append({"day": int(state.day), "season": int(state.season.get("number", 1)), "action": action, "reward": snappedf(reward, 0.01), "focus": focus, "text": text})
	while hist.size() > MAX_HISTORY:
		hist.pop_front()
	agent["history"] = hist
	if not (state.flags.get("agent_log", null) is Array):
		state.flags["agent_log"] = []
	var log: Array = state.flags["agent_log"]
	log.push_front({"day": int(state.day), "npc_id": npc_id, "name": String(npc.name), "focus": focus, "action": action, "reward": snappedf(reward, 0.01), "text": text})
	while log.size() > 24:
		log.pop_back()
	return {"ok": accepted, "action": action, "focus": focus, "reward": reward, "q": q_after, "text": text, "npc_id": npc_id}


static func _order(id: String, day: int) -> int:
	return absi((id + "|" + str(day) + "|agent").hash()) % 100000


static func daily_tick(state: Variant, db_path: String = GameDB.DB_PATH) -> Dictionary:
	if state == null or state.npcs.is_empty():
		return {"count": 0, "results": []}
	var db := GameDB.load_db(db_path)
	if not (db.get("agents", null) is Dictionary):
		db["agents"] = {}
	var rng := Util.rng(state.seed_value, "npc_agent", int(state.day) + int(state.season.get("number", 1)) * 1000)
	var active: Array = state.season.get("active", [])
	var candidates: Array = []
	for id in state.npcs.keys():
		var npc: Dictionary = state.npcs[id]
		var role := String(npc.get("role", ""))
		if not (role in ["contestant", "judge", "host", "mentor"]):
			continue
		if role == "contestant" and not (id in active):
			continue
		if String(npc.get("status", "")) in ["eliminated", "out"]:
			continue
		var a := ensure_agent(npc, db)
		if int(a.get("last_day", 0)) == int(state.day):
			continue
		candidates.append(String(id))
	candidates.sort_custom(func(a, b): return _order(a, int(state.day)) < _order(b, int(state.day)))
	var picks: Array = candidates.slice(0, mini(DAILY_AGENTS, candidates.size()))
	var results: Array = []
	for id in picks:
		var npc2: Dictionary = state.npcs[id]
		var plan := plan_day(state, npc2, rng)
		var res := execute(state, id, plan, rng)
		res["name"] = String(npc2.name)
		results.append(res)
	if not results.is_empty():
		var table: Dictionary = db["agents"]
		for id in state.npcs.keys():
			var n2: Dictionary = state.npcs[id]
			if n2.get("agent", null) is Dictionary:
				var a2: Dictionary = n2.agent
				if bool(a2.get("loaded_weights", false)) or not picks.has(String(id)):
					table[agent_key(n2)] = export_weights(n2)
		GameDB.save_db(db, db_path)
		state.flags["agent_seq"] = int(state.flags.get("agent_seq", 0)) + results.size()
	return {"count": results.size(), "results": results}


# ------------------------------------------------------------------ player actions

static func on_player_action(state: Variant, npc_id: String, player_action: String, delta: int) -> Dictionary:
	if state == null or not state.npcs.has(npc_id):
		return {}
	var npc: Dictionary = state.npcs[npc_id]
	ensure_agent(npc)
	var key := state_key(npc)
	var action := "text"
	var reward := reward_for_delta(delta)
	match player_action:
		"gift":
			action = "visit"
			reward = clampf(0.55 + float(delta) / 16.0, -0.5, 1.0)
		"talk":
			action = "text"
		"hang_out", "romance":
			action = "visit"
			if player_action == "romance":
				reward = 0.9
		"argue":
			action = "defy"
			reward = clampf(-0.4 + float(delta) / 12.0, -1.0, 0.2)
		"apologise":
			action = "apologise"
			reward = clampf(0.55 + float(delta) / 12.0, -0.3, 1.0)
		"train", "advice", "negotiate":
			action = "praise"
	var q_after := learn(npc, key, action, reward, state_key(npc), 0.3)
	var agent: Dictionary = npc.agent
	agent["last_action"] = action
	agent["last_reward"] = reward
	return {"action": action, "reward": reward, "q": q_after, "key": key}


# ------------------------------------------------------------------ debug view

static func strategy_summary(npc: Dictionary) -> String:
	var agent := ensure_agent(npc)
	var key := state_key(npc)
	var row := q_values(npc, key)
	var parts: Array = []
	for a in ACTIONS:
		parts.append("%s %+.2f" % [String(ACTION_LABELS.get(a, a)), float(row[a])])
	return "State %s | epsilon %.2f | %s" % [key, float(agent.epsilon), "  ".join(parts)]


static func debug_rows(state: Variant, max_rows: int = 8) -> Array:
	if state == null:
		return []
	var out: Array = []
	for id in state.npcs.keys():
		var npc: Dictionary = state.npcs[id]
		var role := String(npc.get("role", ""))
		if not (role in ["contestant", "judge", "host", "mentor"]):
			continue
		if role == "contestant" and not (String(id) in state.season.get("active", [])):
			continue
		var agent := ensure_agent(npc)
		if int(agent.get("updates", 0)) == 0 and out.size() >= 3:
			continue
		var key := state_key(npc)
		var recalled := NPCMemory.recall_best(npc, {"tags": ["gift", "argue", "reject", "stage", "call", "visit"], "day": int(state.day), "season": int(state.season.get("number", 1))})
		out.append({
			"id": String(id), "name": String(npc.name), "role": role,
			"focus": String(agent.get("intent", {}).get("focus", "-")),
			"last_action": String(ACTION_LABELS.get(String(agent.get("last_action", "-")), String(agent.get("last_action", "-")))),
			"last_reward": float(agent.get("last_reward", 0.0)),
			"best_action": String(ACTION_LABELS.get(best_action(npc, key), best_action(npc, key))),
			"epsilon": float(agent.get("epsilon", 0.3)), "updates": int(agent.get("updates", 0)),
			"state": key, "q": q_values(npc, key).duplicate(),
			"recalled": String(recalled.get("detail", "no key memory yet")),
		})
		if out.size() >= max_rows:
			break
	return out
