extends GutTest

func before_each() -> void:
	RaidService.reset_raid()
	SaveService.save_path = "user://probe_%d.json" % Time.get_ticks_usec()
	SaveService.reset_profile()
	InventoryService.clear_warehouse()
	MissionService.reset()
	EconomyService.reset()

func after_each() -> void:
	SaveService.set_default_path()

func _s(id: StringName, n: int = 1, sb := false) -> ItemStack:
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(id)
	s.count = n
	s.soulbound = sb
	return s

func _m(id: StringName, objs: Array) -> void:
	MissionService.register_template(Fixtures.mission(id, objs))
	MissionService._states[id] = MissionService.State.AVAILABLE
	MissionService.accept(id)

func test_warehouse_and_cash_are_persisted() -> void:
	InventoryService.add_stack(_s(&"rifle"))
	EconomyService.cash = 4321
	SaveService.save()
	var f := FileAccess.get_file_as_string(SaveService.save_path)
	assert_string_contains(f, "rifle")
	assert_string_contains(f, "4321")

func test_sell_removes_item() -> void:
	InventoryService.add_stack(_s(&"rifle"))
	var st: ItemStack = InventoryService.warehouse[0]
	EconomyService.sell(st)
	assert_eq(InventoryService.count_item(&"rifle"), 0)

func test_two_missions_same_extract() -> void:
	_m(&"a", [Fixtures.objective(2, &"dock")])
	_m(&"b", [Fixtures.objective(2, &"dock")])
	EventBus.player_extracted.emit(&"dock")
	assert_eq(MissionService.get_state(&"a"), MissionService.State.COMPLETED, "a")
	assert_eq(MissionService.get_state(&"b"), MissionService.State.COMPLETED, "b")

func test_extracted_progress_survives_later_death() -> void:
	_m(&"log", [Fixtures.objective(4, &"terminal"), Fixtures.objective(0, &"log_drive")])
	EventBus.interaction_done.emit(&"terminal")
	EventBus.player_extracted.emit(&"dock")
	EventBus.player_died.emit()
	assert_eq(MissionService.get_progress(&"log", &"terminal"), 1)

func test_cannot_deploy_unowned_gear() -> void:
	var loadout: Array[ItemStack] = [_s(&"rifle")]
	var ok: bool = InventoryService.deduct_loadout(loadout)
	assert_false(ok)
	assert_eq(InventoryService.count_item(&"rifle"), 0)

func test_deduct_takes_matching_soulbound() -> void:
	InventoryService.add_stack(_s(&"pistol"))
	InventoryService.add_stack(_s(&"pistol", 1, true))
	var loadout: Array[ItemStack] = [_s(&"pistol", 1, true)]
	InventoryService.deduct_loadout(loadout)
	assert_false(InventoryService.warehouse[0].soulbound, "remaining pistol should be the normal one")

func test_save_load_roundtrip() -> void:
	InventoryService.add_stack(_s(&"rifle"))
	EconomyService.cash = 4321
	SaveService.save()
	InventoryService.clear_warehouse()
	EconomyService.reset()
	SaveService.load_profile()
	assert_eq(InventoryService.count_item(&"rifle"), 1)
	assert_eq(EconomyService.cash, 4321)
