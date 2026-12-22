extends Node
# 部署、撤离、阵亡、超时的唯一入口

var in_raid: bool = false
var _player: PlayerState = null


func _ready() -> void:
	EventBus.player_timed_out.connect(_on_timed_out)


func reset_raid() -> void:
	in_raid = false
	_player = null
	GameState.stop_raid()


func deploy(loadout: Array[ItemStack], player_state: PlayerState) -> bool:
	if in_raid or not InventoryService.deduct_loadout(loadout):
		return false
	SaveService.save()
	player_state.clear()
	for st in loadout:
		player_state.add_item(st.copy())
	_player = player_state
	in_raid = true
	GameState.start_raid()
	return true


func extract(extract_id: StringName, player_state: PlayerState) -> void:
	if not in_raid:
		return
	InventoryService.return_loadout(player_state.all_items())
	EventBus.player_extracted.emit(extract_id)
	_end_raid()


func die(_player_state: PlayerState) -> void:
	if not in_raid:
		return
	EventBus.player_died.emit()
	_end_raid()


func _on_timed_out() -> void:
	if in_raid:
		_end_raid()


func _end_raid() -> void:
	in_raid = false
	GameState.stop_raid()
	if is_instance_valid(_player):
		_player.clear()
	_player = null
	SaveService.save()


# 只能在基地领取；发放的物品直接进仓库
func try_relief() -> Array[ItemStack]:
	var none: Array[ItemStack] = []
	if in_raid:
		return none
	var has_pistol: bool = InventoryService.count_item(&"pistol") > 0
	var has_other: bool = (
		InventoryService.count_item(&"rifle") + InventoryService.count_item(&"shotgun") > 0
	)
	var out: Array[ItemStack] = EconomyService.compute_relief(
		has_pistol, InventoryService.count_item(&"ammo_pistol"), has_other
	)
	for st in out:
		InventoryService.add_stack(st.copy())
	if not out.is_empty():
		SaveService.save()
	return out
