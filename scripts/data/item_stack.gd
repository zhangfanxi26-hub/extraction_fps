class_name ItemStack
extends RefCounted
var data: ItemData
var count: int = 1
var soulbound: bool = false

func copy() -> ItemStack:
	var s := ItemStack.new()
	s.data = data
	s.count = count
	s.soulbound = soulbound
	return s


func to_dict() -> Dictionary:
	return {"id": String(data.id), "count": count, "soulbound": soulbound}

static func from_dict(d: Dictionary, db: Node) -> ItemStack:
	if not d.has("id"):
		push_error("ItemStack.from_dict: missing id")
		return null
	var item: ItemData = db.get_item(StringName(d["id"]))
	if item == null:
		push_error("ItemStack.from_dict: unknown item id '%s'" % d["id"])
		return null
	var s := ItemStack.new()
	s.data = item
	s.count = int(d.get("count", 1))
	s.soulbound = bool(d.get("soulbound", false))
	return s
