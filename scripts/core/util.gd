class_name Util
extends RefCounted
## Small deterministic helpers shared by the game rules and tests.


static func rng(seed_value: int, tag: String = "", n: int = 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = ("%s|%s|%s" % [str(seed_value), tag, str(n)]).hash()
	return r


static func pick(r: RandomNumberGenerator, arr: Array) -> Variant:
	return arr[r.randi_range(0, arr.size() - 1)]


static func chance(r: RandomNumberGenerator, p: float) -> bool:
	return r.randf() < p


static func rint(r: RandomNumberGenerator, a: int, b: int) -> int:
	return r.randi_range(a, b)


static func rfloat(r: RandomNumberGenerator, a: float, b: float) -> float:
	return r.randf_range(a, b)


static func clamp_stat(v: float) -> float:
	return clampf(v, 0.0, 100.0)


static func pick_unique(r: RandomNumberGenerator, arr: Array, count: int) -> Array:
	var copy: Array = arr.duplicate()
	var out: Array = []
	while out.size() < count and copy.size() > 0:
		var idx := r.randi_range(0, copy.size() - 1)
		out.append(copy[idx])
		copy.remove_at(idx)
	return out


static func weighted_index(r: RandomNumberGenerator, weights: Array) -> int:
	var total := 0.0
	for w in weights:
		total += maxf(0.0, float(w))
	if total <= 0.0:
		return 0
	var roll := r.randf() * total
	var acc := 0.0
	for i in range(weights.size()):
		acc += maxf(0.0, float(weights[i]))
		if roll <= acc:
			return i
	return weights.size() - 1


static func money(v: int) -> String:
	var neg := v < 0
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = " " + s.right(3) + out
		s = s.left(s.length() - 3)
	out = s + out
	return ("-R" if neg else "R") + out


static func signed(v: int) -> String:
	return ("+%d" % v) if v >= 0 else str(v)


static func pct(v: float) -> String:
	return "%d%%" % int(round(v * 100.0))


static func compact(v: float) -> String:
	if absf(v) >= 1000000.0:
		return "%.1fm" % (v / 1000000.0)
	if absf(v) >= 1000.0:
		return "%.1fk" % (v / 1000.0)
	return str(int(round(v)))


static func shuffle(r: RandomNumberGenerator, arr: Array) -> Array:
	var copy: Array = arr.duplicate()
	for i in range(copy.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp: Variant = copy[i]
		copy[i] = copy[j]
		copy[j] = tmp
	return copy


static func sum(arr: Array) -> float:
	var total := 0.0
	for v in arr:
		total += float(v)
	return total


static func avg(arr: Array) -> float:
	if arr.is_empty():
		return 0.0
	return sum(arr) / float(arr.size())


static func roman(n: int) -> String:
	var nums := [10, 9, 5, 4, 1]
	var syms := ["X", "IX", "V", "IV", "I"]
	var out := ""
	var v := clampi(n, 1, 39)
	for i in range(nums.size()):
		while v >= nums[i]:
			out += syms[i]
			v -= nums[i]
	return out
