extends Node

enum State { LOCKED, AVAILABLE, ACTIVE, COMPLETED }

const MISSIONS_DIR := "res://data/missions"
const MAX_ACTIVE := 3

var _states: Dictionary = {}
var _raid_progress: Dictionary = {}
var _committed_progress: Dictionary = {}
var _delivered: Dictionary = {}
var _active: Array[StringName] = []
var _templates: Dictionary = {}


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.interaction_done.connect(_on_interaction_done)
	EventBus.player_extracted.connect(_on_player_extracted)
	EventBus.player_died.connect(_on_player_died)
	EventBus.player_timed_out.connect(_on_player_died)
	_load_templates()


func _load_templates() -> void:
	var dir := DirAccess.open(MISSIONS_DIR)
	if dir == null:
		push_error("MissionService: %s not found" % MISSIONS_DIR)
		return
	for file in dir.get_files():
		var path: String = file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			register_template(load(MISSIONS_DIR.path_join(path)))


func reset() -> void:
	_states.clear()
	_raid_progress.clear()
	_committed_progress.clear()
	_delivered.clear()
	_active.clear()
	_refresh_availability()


func register_template(md) -> void:
	_templates[md.id] = md
	_refresh_availability()


# 全部前置任务完成后才开放；没有前置的任务直接开放
func _refresh_availability() -> void:
	for id in _templates:
		if _states.get(id, State.LOCKED) != State.LOCKED:
			continue
		var ready_to_open := true
		for pre in _templates[id].prerequisite_missions:
			if _states.get(pre, State.LOCKED) != State.COMPLETED:
				ready_to_open = false
		_states[id] = State.AVAILABLE if ready_to_open else State.LOCKED


func accept(mission_id: StringName) -> bool:
	if _states.get(mission_id, State.LOCKED) != State.AVAILABLE:
		return false
	if _active.size() >= MAX_ACTIVE:
		return false
	_states[mission_id] = State.ACTIVE
	_activate(mission_id)
	SaveService.save()
	return true


func _activate(mission_id: StringName) -> void:
	_active.append(mission_id)
	for bucket: Dictionary in [_raid_progress, _committed_progress, _delivered]:
		if not bucket.has(mission_id):
			bucket[mission_id] = {}


# 返回进行中任务里匹配的 [mission_id, objective]
func _matching(type: int, target_id: StringName) -> Array:
	var out: Array = []
	for mid in _active:
		var md = _templates.get(mid)
		if md == null:
			continue
		for obj in md.objectives:
			if obj.type == type and obj.target_id == target_id:
				out.append([mid, obj])
	return out


func _add(bucket: Dictionary, mid: StringName, target_id: StringName) -> void:
	bucket[mid][target_id] = bucket[mid].get(target_id, 0) + 1


func _on_enemy_killed(enemy_id: StringName, _faction_id: StringName) -> void:
	for hit in _matching(ObjectiveData.Type.ELIMINATE, enemy_id):
		if hit[1].requires_extraction:
			_add(_raid_progress, hit[0], enemy_id)
		else:
			# 保留进度：只记到永久进度，并立即写盘
			_add(_committed_progress, hit[0], enemy_id)
			_check_complete(hit[0])
			SaveService.save()


func _on_area_entered(area_id: StringName) -> void:
	for hit in _matching(ObjectiveData.Type.EXPLORE, area_id):
		_add(_raid_progress, hit[0], area_id)


func _on_interaction_done(target_id: StringName) -> void:
	for hit in _matching(ObjectiveData.Type.INTERACT, target_id):
		_add(_raid_progress, hit[0], target_id)


func _on_player_extracted(extract_id: StringName) -> void:
	for hit in _matching(ObjectiveData.Type.EXTRACT, extract_id):
		_add(_raid_progress, hit[0], extract_id)
	for mid in _active.duplicate():
		for target in _raid_progress[mid]:
			_committed_progress[mid][target] = (
				_committed_progress[mid].get(target, 0) + _raid_progress[mid][target]
			)
		_raid_progress[mid] = {}
		_check_complete(mid)


func _on_player_died() -> void:
	# 只丢弃本局暂存进度；已提交的进度和交付数不动
	for mid in _active:
		_raid_progress[mid] = {}


func deliver(mission_id: StringName, item_id: StringName, count: int) -> int:
	if not _active.has(mission_id) or not _templates.has(mission_id):
		return 0
	var needed: int = 0
	for obj in _templates[mission_id].objectives:
		if obj.type == ObjectiveData.Type.RETRIEVE and obj.target_id == item_id:
			needed += obj.count
	var already: int = _delivered[mission_id].get(item_id, 0)
	var wanted: int = mini(count, needed - already)
	var actual: int = mini(wanted, InventoryService.count_item(item_id))
	if actual <= 0:
		return 0
	InventoryService.remove_item(item_id, actual)
	_delivered[mission_id][item_id] = already + actual
	EventBus.item_delivered.emit(item_id, actual)
	_check_complete(mission_id)
	SaveService.save()
	return actual


func _check_complete(mission_id: StringName) -> void:
	if not _active.has(mission_id) or not _templates.has(mission_id):
		return
	var md = _templates[mission_id]
	for obj in md.objectives:
		if obj.type == ObjectiveData.Type.RETRIEVE:
			if _delivered[mission_id].get(obj.target_id, 0) < obj.count:
				return
		else:
			var needed: int = obj.count if obj.type == ObjectiveData.Type.ELIMINATE else 1
			if _committed_progress[mission_id].get(obj.target_id, 0) < needed:
				return
	_states[mission_id] = State.COMPLETED
	_active.erase(mission_id)
	_grant_rewards(md)
	_refresh_availability()


func _grant_rewards(md) -> void:
	EconomyService.cash += md.reward_money
	for item_id in md.reward_items:
		var s := ItemStack.new()
		s.data = ItemDatabase.get_item(item_id)
		s.count = md.reward_items[item_id]
		InventoryService.add_stack(s)
	var profile: Dictionary = SaveService.get_profile()
	for unlock in md.reward_unlocks:
		if not String(unlock) in profile["unlocks"]:
			profile["unlocks"].append(String(unlock))
	var rep: Dictionary = profile["reputation"]
	for fid in md.reward_reputation:
		var key := String(fid)
		rep[key] = clampi(int(rep.get(key, 0)) + int(md.reward_reputation[fid]), -100, 100)


func get_state(mission_id: StringName) -> int:
	return _states.get(mission_id, State.LOCKED)


func get_delivered(mission_id: StringName, item_id: StringName) -> int:
	return _delivered.get(mission_id, {}).get(item_id, 0)


func get_progress(mission_id: StringName, target_id: StringName) -> int:
	var raid: int = _raid_progress.get(mission_id, {}).get(target_id, 0)
	var committed: int = _committed_progress.get(mission_id, {}).get(target_id, 0)
	return committed + raid


func export_states() -> Dictionary:
	var out: Dictionary = {}
	for k in _states:
		out[String(k)] = _states[k]
	return out


func export_committed() -> Dictionary:
	return _committed_progress.duplicate(true)


func export_delivered() -> Dictionary:
	return _delivered.duplicate(true)


func import_states(states: Dictionary, committed: Dictionary, delivered: Dictionary) -> void:
	_states.clear()
	_raid_progress.clear()
	_active.clear()
	_import_counts(_committed_progress, committed)
	_import_counts(_delivered, delivered)
	for k in states:
		var id := StringName(k)
		_states[id] = int(states[k])
		if _states[id] == State.ACTIVE:
			_activate(id)
	_refresh_availability()


func _import_counts(into: Dictionary, from: Dictionary) -> void:
	into.clear()
	for mid in from:
		var counts: Dictionary = {}
		for target in from[mid]:
			counts[StringName(target)] = int(from[mid][target])
		into[StringName(mid)] = counts
