extends GutTest

func before_each() -> void:
	RaidService.reset_raid()
	SaveService.save_path = "user://test_%d.json" % Time.get_ticks_usec()
	SaveService.reset_profile()
	InventoryService.clear_warehouse()
	MissionService.reset()
	EconomyService.reset()

func after_each() -> void:
	if FileAccess.file_exists(SaveService.save_path):
		DirAccess.remove_absolute(SaveService.save_path)
	if FileAccess.file_exists(SaveService.save_path + ".tmp"):
		DirAccess.remove_absolute(SaveService.save_path + ".tmp")
	SaveService.set_default_path()


func _stack(id: StringName, count: int = 1, sb: bool = false) -> ItemStack:
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(id)
	s.count = count
	s.soulbound = sb
	return s

func test_add_and_count() -> void:
	InventoryService.add_stack(_stack(&"bandage", 2))
	assert_eq(InventoryService.count_item(&"bandage"), 2)

func test_stack_merge_same_soulbound() -> void:
	InventoryService.add_stack(_stack(&"bandage", 2))
	InventoryService.add_stack(_stack(&"bandage", 3))
	assert_eq(InventoryService.warehouse.size(), 1)
	assert_eq(InventoryService.count_item(&"bandage"), 5)

func test_soulbound_not_merged_with_normal() -> void:
	InventoryService.add_stack(_stack(&"ammo_pistol", 10))
	InventoryService.add_stack(_stack(&"ammo_pistol", 10, true))
	assert_eq(InventoryService.warehouse.size(), 2)
	assert_eq(InventoryService.count_item(&"ammo_pistol"), 20)

func test_deduct_and_return_loadout() -> void:
	InventoryService.add_stack(_stack(&"pistol", 1))
	InventoryService.add_stack(_stack(&"bandage", 2))
	var loadout: Array[ItemStack] = [_stack(&"pistol", 1), _stack(&"bandage", 2)]
	InventoryService.deduct_loadout(loadout)
	assert_eq(InventoryService.count_item(&"pistol"), 0)
	assert_eq(InventoryService.count_item(&"bandage"), 0)

func test_extract_returns_all_items() -> void:
	InventoryService.add_stack(_stack(&"pistol", 1))
	InventoryService.add_stack(_stack(&"bandage", 2))
	var loadout: Array[ItemStack] = [_stack(&"pistol", 1), _stack(&"bandage", 2)]
	InventoryService.deduct_loadout(loadout)
	var ps := PlayerState.new()
	ps.add_item(_stack(&"pistol", 1))
	ps.add_item(_stack(&"bandage", 2))
	ps.add_item(_stack(&"med_box", 1))
	InventoryService.return_loadout(ps.all_items())
	assert_eq(InventoryService.count_item(&"pistol"), 1)
	assert_eq(InventoryService.count_item(&"bandage"), 2)
	assert_eq(InventoryService.count_item(&"med_box"), 1)
	ps.free()

func test_force_quit_after_deploy_loses_gear() -> void:
	InventoryService.add_stack(_stack(&"rifle"))
	SaveService.save()
	InventoryService.clear_warehouse()
	SaveService.load_profile()
	assert_eq(InventoryService.count_item(&"rifle"), 1, "未部署时读档应还在")
	var ps := PlayerState.new()
	assert_true(RaidService.deploy([_stack(&"rifle")] as Array[ItemStack], ps))
	InventoryService.clear_warehouse()
	SaveService.load_profile()
	assert_eq(InventoryService.count_item(&"rifle"), 0)
	RaidService.reset_raid()
	ps.free()
