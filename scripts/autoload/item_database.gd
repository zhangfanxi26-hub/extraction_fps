extends Node
const ITEMS_DIR := "res://data/items"
var _items: Dictionary = {}

func _ready() -> void:
	_reload()

func _reload() -> void:
	_items.clear()
	var dir := DirAccess.open(ITEMS_DIR)
	if dir == null:
		push_warning("ItemDatabase: %s not found, using built-in defaults" % ITEMS_DIR)
		_register_defaults()
		return
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		if f.trim_suffix(".remap").ends_with(".tres"):
			var res := load(ITEMS_DIR + "/" + f.trim_suffix(".remap")) as ItemData
			if res != null and res.id != &"":
				_items[res.id] = res
		f = dir.get_next()
	dir.list_dir_end()
	if _items.is_empty():
		_register_defaults()

func _register_defaults() -> void:
	_add("ammo_pistol", "手枪弹药", ItemData.Category.LOOT, 999, 80, &"pistol", 30)
	_add("ammo_rifle", "步枪弹药", ItemData.Category.LOOT, 999, 150, &"rifle", 30)
	_add("ammo_shell", "霰弹", ItemData.Category.LOOT, 999, 150, &"shell", 12)
	_add("bandage", "绷带", ItemData.Category.LOOT, 99, 80)
	_add("medkit", "急救包", ItemData.Category.LOOT, 10, 400)
	_add("pistol", "基础手枪", ItemData.Category.EQUIPMENT, 1, 800)
	_add("rifle", "步枪", ItemData.Category.EQUIPMENT, 1, 2500)
	_add("shotgun", "霰弹枪", ItemData.Category.EQUIPMENT, 1, 2200)
	_add("med_box", "药箱", ItemData.Category.QUEST_ITEM, 10, 300)
	_add("log_drive", "日志硬盘", ItemData.Category.QUEST_ITEM, 10, 500)
	_add("battery_cell", "电池芯", ItemData.Category.QUEST_ITEM, 10, 400)

func _add(id: String, name: String, cat: ItemData.Category, stack: int, value: int, ammo: StringName = &"", unit: int = 1) -> void:
	var item := ItemData.new()
	item.id = StringName(id)
	item.display_name = name
	item.category = cat
	item.max_stack = stack
	item.base_value = value
	item.ammo_type = ammo
	item.price_unit = unit
	_items[item.id] = item

func get_item(id: StringName) -> ItemData:
	return _items.get(id, null)

func has_item(id: StringName) -> bool:
	return _items.has(id)
