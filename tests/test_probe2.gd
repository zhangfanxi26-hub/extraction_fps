extends GutTest

func before_each() -> void:
	RaidService.reset_raid()
	SaveService.save_path = "user://p2_%d.json" % Time.get_ticks_usec()
	SaveService.reset_profile()
	InventoryService.clear_warehouse()
	MissionService.reset()
	EconomyService.reset()

func after_each() -> void:
	SaveService.set_default_path()

func _s(id: StringName, n: int = 1, sb: bool = false) -> ItemStack:
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(id)
	s.count = n
	s.soulbound = sb
	return s

func _m(id: StringName, objs: Array) -> void:
	MissionService.register_template(Fixtures.mission(id, objs))
	MissionService._states[id] = MissionService.State.AVAILABLE
	MissionService.accept(id)

func test_two_kills_count_as_two() -> void:
	_m(&"k", [Fixtures.objective(1, &"grunt", 4, false)])
	EventBus.enemy_killed.emit(&"grunt", &"breaker")
	EventBus.enemy_killed.emit(&"grunt", &"breaker")
	assert_eq(MissionService.get_progress(&"k", &"grunt"), 2)

func test_active_mission_survives_reload() -> void:
	_m(&"r", [Fixtures.objective(0, &"med_box", 2)])
	SaveService.save()
	MissionService.reset()
	SaveService.load_profile()
	InventoryService.add_stack(_s(&"med_box", 2))
	assert_eq(MissionService.deliver(&"r", &"med_box", 2), 2)

func test_same_item_twice_in_loadout() -> void:
	InventoryService.add_stack(_s(&"rifle"))
	var loadout: Array[ItemStack] = [_s(&"rifle"), _s(&"rifle")]
	assert_false(InventoryService.deduct_loadout(loadout))

func test_soulbound_cannot_be_laundered() -> void:
	InventoryService.add_stack(_s(&"pistol", 1, true))
	var loadout: Array[ItemStack] = [_s(&"pistol")]
	if InventoryService.deduct_loadout(loadout):
		InventoryService.return_loadout(loadout)
	assert_eq(InventoryService.count_item(&"pistol"), 1)

func test_oversell_pays_only_for_owned() -> void:
	InventoryService.add_stack(_s(&"bandage", 1))
	EconomyService.sell(_s(&"bandage", 100))
	assert_lte(EconomyService.cash, 1000 + 48)

func test_reward_without_prior_reset() -> void:
	SaveService._profile = {}
	var m = Fixtures.mission(&"rw", [Fixtures.objective(2, &"dock")])
	m.reward_reputation = {"mutual": 5}
	MissionService.register_template(m)
	MissionService._states[&"rw"] = MissionService.State.AVAILABLE
	MissionService.accept(&"rw")
	EventBus.player_extracted.emit(&"dock")
	assert_eq(SaveService.get_profile().get("reputation", {}).get("mutual", 0), 5)

func test_timer_stops_after_extract() -> void:
	GameState.start_raid()
	var ps := PlayerState.new()
	RaidService.reset_raid()
	assert_true(RaidService.deploy([] as Array[ItemStack], ps))
	RaidService.extract(&"dock", ps)
	assert_false(GameState._running)
	ps.free()
