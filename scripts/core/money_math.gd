class_name MoneyMath
extends RefCounted
## Money rules: royalties, releases, tours, endorsements and contracts.

const STREAM_RATE := 0.08
const INDIE_ROYALTY := 85.0
const SINGLE_BUDGETS := [800, 3000, 9000]
const SINGLE_TIERS := ["Demo budget", "Radio push", "Full campaign"]
const ALBUM_BUDGETS := [4000, 12000, 30000]
const ALBUM_TIERS := ["Studio basics", "Producer polish", "Big label push"]
const TOUR_TIERS := [
	{"key": "Club Run", "capacity": 600, "shows": 4, "ticket": 180, "base_cost": 60000, "fan_req": 800, "blurb": "Four sweaty rooms. Cheap to run, hard to lose on."},
	{"key": "Theatre Tour", "capacity": 1800, "shows": 5, "ticket": 320, "base_cost": 350000, "fan_req": 8000, "blurb": "Proper productions in five cities. Needs a real fanbase."},
	{"key": "Arena Spectacular", "capacity": 12000, "shows": 3, "ticket": 550, "base_cost": 3500000, "fan_req": 50000, "blurb": "Big screens, big crew, big risk. Only for a household name."},
]
const WEEKLY_LIVING_COST := 250


static func royalty_payout(streams: int, rate_per_stream: float, royalty_pct: float, manager_pct: float = 0.0) -> Dictionary:
	var s := maxi(0, streams)
	var gross := float(s) * rate_per_stream
	var royalty := gross * clampf(royalty_pct, 0.0, 100.0) / 100.0
	var cut := royalty * clampf(manager_pct, 0.0, 100.0) / 100.0
	var net := royalty - cut
	return {"gross": gross, "royalty": royalty, "manager_cut": cut, "net": net}


static func single_economics(fans: float, quality: float, tier: int, royalty_pct: float, manager_pct: float = 0.0) -> Dictionary:
	var t := clampi(tier, 0, 2)
	var cost := int(SINGLE_BUDGETS[t])
	var q := clampf(quality, 0.0, 1.0)
	var streams := int((sqrt(maxf(fans, 50.0)) * 140.0 + maxf(fans, 0.0) * 1.8) * (0.50 + q) * (0.85 + 0.20 * float(t)))
	var pay := royalty_payout(streams, STREAM_RATE, royalty_pct, manager_pct)
	return {"cost": cost, "streams": streams, "gross": pay.gross, "royalty": pay.royalty, "manager_cut": pay.manager_cut, "net": pay.net, "profit": pay.net - float(cost)}


static func album_economics(fans: float, quality: float, tier: int, royalty_pct: float, manager_pct: float = 0.0) -> Dictionary:
	var t := clampi(tier, 0, 2)
	var cost := int(ALBUM_BUDGETS[t])
	var q := clampf(quality, 0.0, 1.0)
	var streams := int((sqrt(maxf(fans, 50.0)) * 300.0 + maxf(fans, 0.0) * 5.5) * (0.50 + q) * (0.85 + 0.22 * float(t)))
	var pay := royalty_payout(streams, STREAM_RATE, royalty_pct, manager_pct)
	return {"cost": cost, "streams": streams, "gross": pay.gross, "royalty": pay.royalty, "manager_cut": pay.manager_cut, "net": pay.net, "profit": pay.net - float(cost)}


static func tour_economics(tier: int, fans: float, reputation: float, manager_skill: float = 0.0) -> Dictionary:
	var t := clampi(tier, 0, TOUR_TIERS.size() - 1)
	var info: Dictionary = TOUR_TIERS[t]
	var req := float(info.fan_req)
	var fill := clampf(0.10 + maxf(0.0, fans) / (req * 12.0) + clampf(reputation, -100.0, 100.0) / 600.0 + clampf(manager_skill, 0.0, 1.0) * 0.20, 0.08, 0.98)
	var attendance := int(float(info.capacity) * float(info.shows) * fill)
	var revenue := attendance * int(info.ticket)
	var cost := int(float(info.base_cost) * (1.0 - 0.25 * clampf(manager_skill, 0.0, 1.0)))
	var profit := revenue - cost
	var fans_gain := int(float(attendance) * 0.08) + int(float(info.shows) * 25.0)
	return {"tier": t, "key": info.key, "fill": fill, "attendance": attendance, "revenue": revenue, "cost": cost, "profit": profit, "fans_gain": fans_gain}


static func endorsement_schedule(total: int, weeks: int) -> Dictionary:
	var w := maxi(1, weeks)
	var signing := int(float(total) * 0.4)
	var rest := total - signing
	var weekly := rest / w
	var last_week := rest - weekly * (w - 1)
	return {"total": total, "signing_bonus": signing, "weekly": weekly, "last_week": last_week, "weeks": w}


static func endorsement_eligible(offer: Dictionary, fans: float, reputation: float) -> bool:
	return fans >= float(offer.get("req_fans", 0)) and reputation >= float(offer.get("req_rep", -100))


static func can_afford(cost: int, money: int) -> bool:
	return money >= cost


static func buyout_fee(deal: Dictionary) -> int:
	return int(deal.get("buyout_fee", 0))


static func contract_quality(deal: Dictionary) -> float:
	# Used to compare offers for the UI and by the manager. Higher is better for the artist.
	var advance_part := clampf(float(deal.get("advance", 0)) / 500000.0, 0.0, 1.0) * 0.30
	var royalty_part := clampf(float(deal.get("royalty_pct", 0)) / 40.0, 0.0, 1.0) * 0.45
	var freedom := 1.0 - clampf(float(deal.get("buyout_fee", 0)) / 800000.0, 0.0, 1.0) * 0.5 - clampf(float(deal.get("clause_360", 0)) / 30.0, 0.0, 1.0) * 0.5
	return advance_part + royalty_part + 0.25 * freedom
