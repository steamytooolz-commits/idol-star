class_name Billing
extends RefCounted
## Google Play Billing hook layer. The game never ships a Play key and never
## needs one to play. When a Play Billing bridge is installed (an Android
## plugin registered as the "IdolStarBilling" or "PlayBilling" singleton, with
## purchase(product_id), restorePurchases() and queryProducts(ids) methods)
## calls are forwarded to it. Otherwise a local test provider is used and
## every unlock is marked as test mode in the Store and in the entitlement.

const PRODUCT_MAP := {
	"world_tour": "idolstar_pack_world_tour",
	"duets_groups": "idolstar_pack_duets_groups",
	"producer_songwriter": "idolstar_pack_producer_songwriter",
	"judges_feuds": "idolstar_pack_judges_feuds",
	"rewards": "idolstar_pack_rewards",
}
const BRIDGE_NAMES := ["IdolStarBilling", "PlayBilling"]


static func bridge() -> Object:
	for n in BRIDGE_NAMES:
		if Engine.has_singleton(n):
			var obj: Variant = Engine.get_singleton(n)
			if obj is Object:
				return obj as Object
	return null


static func provider_name() -> String:
	var b := bridge()
	if b != null and b.has_method("purchase"):
		return "play"
	return "test"


static func mode() -> String:
	return "test" if provider_name() == "test" else "play"


static func mode_label() -> String:
	if mode() == "test":
		return "TEST MODE - no Play account connected"
	return "Google Play Billing"


static func product_id(pack_id: String) -> String:
	return String(PRODUCT_MAP.get(pack_id, "idolstar_pack_" + pack_id))


static func query_products() -> Array:
	var out: Array = []
	for p in DLC.PACKS:
		out.append({"pack_id": String(p.id), "product_id": product_id(String(p.id)), "title": String(p.title), "price": String(p.price), "provider": provider_name(), "test_mode": mode() == "test"})
	return out


static func purchase(pack_id: String) -> Dictionary:
	if DLC.pack(pack_id).is_empty():
		return {"ok": false, "msg": "Unknown pack."}
	if DLC.owns(pack_id):
		return {"ok": true, "already_owned": true, "msg": "You already own this pack."}
	var b := bridge()
	if provider_name() == "play" and b != null:
		# The bridge reports its result through the purchase_completed signal.
		# The Store screen listens and then calls confirm_play_purchase().
		if b.has_method("purchase"):
			b.call("purchase", product_id(pack_id))
			return {"ok": true, "pending": true, "test_mode": false, "msg": "Opening Google Play Billing..."}
	# Local test provider: simulated purchase, clearly marked.
	return DLC.grant(pack_id, "test_billing", true, "simulated purchase")


static func confirm_play_purchase(pack_id: String, receipt: String = "") -> Dictionary:
	# Called by the Store screen when the native bridge reports a completed
	# purchase. A receipt token is kept with the entitlement for restore.
	var res := DLC.grant(pack_id, "billing", false, receipt.substr(0, 12))
	res["msg"] = "Purchase complete: %s." % String(DLC.pack(pack_id).title)
	return res


static func restore() -> Array:
	var b := bridge()
	if provider_name() == "play" and b != null and b.has_method("restorePurchases"):
		b.call("restorePurchases")
		# The bridge then emits purchase_completed for each owned product; the
		# Store screen applies them with confirm_play_purchase().
		return DLC.all_owned()
	return DLC.all_owned()
