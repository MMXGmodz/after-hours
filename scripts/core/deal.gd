class_name Deal
extends RefCounted
## A sale arrangement between the player and a customer.

enum Status { OFFERED, ACCEPTED, DONE, MISSED, DECLINED, EXPIRED }
enum Complaint { NONE, OPEN, REFUNDED, IGNORED }

var id: int = 0
var customer: String = ""
var family: String = "lumen"
var product: String = ""     # optional: one specific product of the family
var qty: int = 1
var price: int = 10          # per unit
var min_quality: int = 0
var req_effect: String = ""  # optional: every unit must carry this effect
var spot: String = ""
var offered_at: int = 0
var respond_by: int = 0      # offer expires if not answered
var window_start: int = 0
var window_end: int = 0
var status: int = Status.OFFERED
var countered: bool = false
var complaint: int = Complaint.NONE
var refund: int = 0
var complaint_until: int = 0

func total() -> int:
	return qty * price

func is_open() -> bool:
	return status == Status.OFFERED or status == Status.ACCEPTED

func to_dict() -> Dictionary:
	return {"id": id, "c": customer, "fam": family, "prod": product, "qty": qty, "price": price, "minq": min_quality, "fx": req_effect,
		"spot": spot, "at": offered_at, "by": respond_by, "ws": window_start, "we": window_end, "st": status,
		"ctr": countered, "cmp": complaint, "ref": refund, "cmpu": complaint_until}

static func from_dict(d: Dictionary) -> Deal:
	var x := Deal.new()
	x.id = int(d.get("id", 0))
	x.customer = String(d.get("c", ""))
	x.family = String(d.get("fam", "lumen"))
	x.product = String(d.get("prod", ""))
	x.qty = int(d.get("qty", 1))
	x.price = int(d.get("price", 10))
	x.min_quality = int(d.get("minq", 0))
	x.req_effect = String(d.get("fx", ""))
	x.spot = String(d.get("spot", ""))
	x.offered_at = int(d.get("at", 0))
	x.respond_by = int(d.get("by", 0))
	x.window_start = int(d.get("ws", 0))
	x.window_end = int(d.get("we", 0))
	x.status = int(d.get("st", 0))
	x.countered = bool(d.get("ctr", false))
	x.complaint = int(d.get("cmp", 0))
	x.refund = int(d.get("ref", 0))
	x.complaint_until = int(d.get("cmpu", 0))
	return x
