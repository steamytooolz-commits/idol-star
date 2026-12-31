class_name Voting
extends RefCounted
## Public vote maths. Fans, performance, likeability, scandal heat, region and
## genre all move the share. Each region votes separately, then regions are weighted.

const HOME_BONUS := 0.50
const SCANDAL_PENALTY := 0.16
const FAN_EXPONENT := 0.5


static func entrant(id: String, region: String, genre: String, fans: float, performance: float, likeability: float = 55.0, scandal_heat: float = 0.0, reputation: float = 0.0) -> Dictionary:
	return {"id": id, "region": region, "genre": genre, "fans": maxf(1.0, fans), "performance": clampf(performance, 0.0, 100.0), "likeability": clampf(likeability, 0.0, 100.0), "scandal_heat": maxf(0.0, scandal_heat), "reputation": clampf(reputation, -100.0, 100.0)}


static func audience_mood(entrants: Array) -> float:
	if entrants.is_empty():
		return 0.0
	var like_sum := 0.0
	var perf_sum := 0.0
	var scandal_sum := 0.0
	for e in entrants:
		like_sum += float(e.get("likeability", 55.0))
		perf_sum += float(e.get("performance", 60.0))
		scandal_sum += float(e.get("scandal_heat", 0.0))
	var n := float(entrants.size())
	var raw := ((like_sum / n) - 55.0) / 45.0 * 0.6 + ((perf_sum / n) - 60.0) / 40.0 * 0.6 - (scandal_sum / n) * 0.25
	return clampf(raw, -1.0, 1.0)


static func _base_appeal(e: Dictionary, mood: float, momentum: Dictionary) -> float:
	var fans := maxf(1.0, float(e.get("fans", 1.0)))
	var perf := clampf(float(e.get("performance", 50.0)), 0.0, 100.0)
	var like := clampf(float(e.get("likeability", 55.0)), 0.0, 100.0)
	var scandal := maxf(0.0, float(e.get("scandal_heat", 0.0)))
	var perf_factor := 0.55 + 0.90 * (perf / 100.0)
	var like_factor := 0.80 + 0.40 * (like / 100.0)
	var scandal_factor := 1.0 - SCANDAL_PENALTY * minf(scandal, 5.0)
	var mood_factor := 1.0 + 0.08 * clampf(mood, -1.0, 1.0)
	var mom := 1.0 + clampf(float(momentum.get(e.id, 0.0)), -0.3, 0.3)
	return pow(fans, FAN_EXPONENT) * perf_factor * like_factor * scandal_factor * mood_factor * mom


static func compute_regional(entrants: Array, context: Dictionary = {}) -> Dictionary:
	var mood := float(context.get("audience_mood", audience_mood(entrants)))
	var momentum: Dictionary = context.get("momentum", {})
	var region_swing: Dictionary = context.get("regional_swing", {})
	var raw: Dictionary = {}
	for e in entrants:
		raw[e.id] = _base_appeal(e, mood, momentum)
	var result := {}
	for rk in WorldData.REGION_KEYS:
		var region_info: Dictionary = WorldData.REGIONS[rk]
		var scores: Dictionary = {}
		var total := 0.0
		for e in entrants:
			var home := HOME_BONUS if e.region == rk else 0.0
			var genre_bonus := float(region_info.genre_bonus.get(e.genre, 0.0))
			var swing := float(region_swing.get("%s:%s" % [rk, e.id], 1.0))
			var s: float = float(raw[e.id]) * (1.0 + home) * (1.0 + genre_bonus) * swing
			scores[e.id] = maxf(0.000001, s)
			total += scores[e.id]
		for id in scores.keys():
			scores[id] = scores[id] / total
		result[rk] = scores
	return result


static func compute_shares(entrants: Array, context: Dictionary = {}) -> Dictionary:
	var regional := compute_regional(entrants, context)
	var out: Dictionary = {}
	for e in entrants:
		out[e.id] = 0.0
	for rk in WorldData.REGION_KEYS:
		var w := float(WorldData.REGIONS[rk].weight)
		for id in out.keys():
			out[id] += w * float(regional[rk].get(id, 0.0))
	# eliminate floating dust so the result sums to exactly 1 within FP error
	var total := 0.0
	for id in out.keys():
		total += out[id]
	if total > 0.0:
		for id in out.keys():
			out[id] = out[id] / total
	return out


static func ranked(shares: Dictionary) -> Array:
	var ids: Array = shares.keys()
	ids.sort_custom(func(a, b):
		if float(shares[a]) == float(shares[b]):
			return String(a) < String(b)
		return float(shares[a]) > float(shares[b]))
	return ids


static func share_percent(shares: Dictionary, id: String) -> String:
	return "%.1f%%" % (float(shares.get(id, 0.0)) * 100.0)
