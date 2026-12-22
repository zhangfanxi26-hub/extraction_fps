extends Node
var save_path: String = "user://save.json"
var _default_path: String = "user://save.json"
var _profile: Dictionary = {}

func _ready() -> void:
	_default_path = save_path
	reset_profile()
	if FileAccess.file_exists(save_path) and not load_profile():
		# 损坏的存档留一份备份，避免被下一次保存覆盖
		DirAccess.copy_absolute(save_path, save_path + ".bak")

func reset_profile() -> void:
	_profile = _defaults()


func _defaults() -> Dictionary:
	return {"cash": 1000, "unlocks": [], "reputation": {"mutual": 0, "hengyuan": 0, "breaker": -50}, "warehouse": [], "mission_states": {}, "mission_committed": {}, "mission_delivered": {}}

func get_profile() -> Dictionary:
	_profile.merge(_defaults())  # 只补缺失的键
	return _profile

func set_default_path() -> void:
	save_path = _default_path

func save() -> bool:
	collect()
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("SaveService: cannot open %s" % tmp)
		return false
	f.store_string(JSON.stringify(_profile))
	f.close()
	var err := DirAccess.rename_absolute(tmp, save_path)
	if err != OK:
		push_error("SaveService: rename failed (%s)" % err)
		return false
	return true

func load_profile() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SaveService: corrupted save, ignoring")
		return false
	reset_profile()
	_profile.merge(parsed, true)
	apply()
	return true

func collect() -> void:
	_profile["warehouse"] = InventoryService.to_dict_array()
	_profile["cash"] = EconomyService.cash
	_profile["mission_states"] = MissionService.export_states()
	_profile["mission_committed"] = MissionService.export_committed()
	_profile["mission_delivered"] = MissionService.export_delivered()

func apply() -> void:
	InventoryService.load_from_dict_array(_profile.get("warehouse", []), ItemDatabase)
	EconomyService.cash = int(_profile.get("cash", 1000))
	MissionService.import_states(_profile.get("mission_states", {}), _profile.get("mission_committed", {}), _profile.get("mission_delivered", {}))
