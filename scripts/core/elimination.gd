class_name EliminationRules
extends RefCounted
## Elimination, judges' save and finale winner rules.


static func _sort_ids_low_first(ids: Array, shares: Dictionary) -> Array:
	var out: Array = ids.duplicate()
	out.sort_custom(func(a, b):
		if float(shares.get(a, 0.0)) == float(shares.get(b, 0.0)):
			return String(a) < String(b)
		return float(shares.get(a, 0.0)) < float(shares.get(b, 0.0)))
	return out


static func bottom_group(shares: Dictionary, elimination_count: int, save_available: bool) -> Array:
	if elimination_count <= 0:
		return []
	var size_needed := elimination_count + (1 if save_available else 0)
	var ids := _sort_ids_low_first(shares.keys(), shares)
	return ids.slice(0, mini(size_needed, ids.size()))


static func resolve(bottom_ids: Array, shares: Dictionary, elimination_count: int, save_target: String = "", save_available: bool = true) -> Dictionary:
	var saved: Array = []
	var save_used := false
	var remaining: Array = []
	for id in bottom_ids:
		if save_available and save_target != "" and id == save_target and not save_used:
			saved.append(id)
			save_used = true
		else:
			remaining.append(id)
	remaining = _sort_ids_low_first(remaining, shares)
	var eliminated: Array = remaining.slice(0, mini(elimination_count, remaining.size()))
	var survive_unsaved: Array = remaining.slice(eliminated.size())
	return {
		"saved": saved, "eliminated": eliminated, "survivors": survive_unsaved,
		"save_used": save_used, "bottom": bottom_ids.duplicate(), "shares": shares.duplicate(),
	}


static func judge_save_target(bottom_ids: Array, shares: Dictionary, singoff_scores: Dictionary, judge_preference: Dictionary) -> String:
	# Judges weigh sing-off performance, public support and their own bias.
	if bottom_ids.is_empty():
		return ""
	var best_id := ""
	var best_val := -1e9
	for id in bottom_ids:
		var val := float(singoff_scores.get(id, 50.0)) * 0.62 + float(shares.get(id, 0.0)) * 100.0 * 0.25 + float(judge_preference.get(id, 0.0)) * 0.13
		if val > best_val:
			best_val = val
			best_id = id
	return best_id


static func choose_winner(finalists: Array) -> Dictionary:
	# finalists: [{id, share, judge}] where judge is the average judge score 0..10.
	# 65% public vote, 35% judges. Both parts are normalised across the finalists.
	var share_sum := 0.0
	var judge_sum := 0.0
	for f in finalists:
		share_sum += maxf(0.0, float(f.share))
		judge_sum += maxf(0.0, float(f.judge))
	var best_id := ""
	var best_index := -1.0
	var best_judge := -1.0
	var table: Array = []
	for f in finalists:
		var s_norm := (float(f.share) / share_sum) if share_sum > 0.0 else 0.0
		var j_norm := (float(f.judge) / judge_sum) if judge_sum > 0.0 else 0.0
		var index := 0.65 * s_norm + 0.35 * j_norm
		table.append({"id": f.id, "index": index, "public": s_norm, "judges": j_norm})
		if index > best_index + 0.0000001 or (absf(index - best_index) <= 0.0000001 and float(f.judge) > best_judge):
			best_index = index
			best_judge = float(f.judge)
			best_id = f.id
	return {"winner": best_id, "index": best_index, "table": table}
