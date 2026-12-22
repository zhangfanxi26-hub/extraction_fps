extends GutTest
# 端到端：用 data/missions 里的真实任务走完整链路

var ps: PlayerState

func before_each() -> void:
	RaidService.reset_raid()
	SaveService.save_path = "user://chain_%d.json" % Time.get_ticks_usec()
	SaveService.reset_profile()
	InventoryService.clear_warehouse()
	MissionService.reset()
	EconomyService.reset()
	ps = PlayerState.new()

func after_each() -> void:
	ps.free()
	DirAccess.remove_absolute(SaveService.save_path)
	SaveService.set_default_path()

func _s(id: StringName, n: int = 1) -> ItemStack:
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(id)
	s.count = n
	return s

func _none() -> Array[ItemStack]:
	return [] as Array[ItemStack]

func _reload() -> void:
	InventoryService.clear_warehouse()
	MissionService.reset()
	EconomyService.reset()
	SaveService.reset_profile()
	assert_true(SaveService.load_profile())

func test_m01_rewards_unlock_and_persist() -> void:
	assert_eq(MissionService.get_state(&"mutual_cold_meds"), MissionService.State.LOCKED)
	assert_true(MissionService.accept(&"mutual_first_run"))
	RaidService.deploy(_none(), ps)
	RaidService.extract(&"dock_fishmarket", ps)
	_reload()
	assert_eq(EconomyService.cash, 1500)
	assert_eq(InventoryService.count_item(&"bandage"), 2)
	assert_eq(int(SaveService.get_profile()["reputation"]["mutual"]), 5)
	assert_eq(MissionService.get_state(&"mutual_cold_meds"), MissionService.State.AVAILABLE)

func test_gear_comes_back_after_extract() -> void:
	InventoryService.add_stack(_s(&"pistol"))
	assert_true(RaidService.deploy([_s(&"pistol")] as Array[ItemStack], ps))
	ps.add_item(_s(&"med_box"))
	RaidService.extract(&"dock_fishmarket", ps)
	_reload()
	assert_eq(InventoryService.count_item(&"pistol"), 1)
	assert_eq(InventoryService.count_item(&"med_box"), 1)

func test_timeout_ends_raid_and_loses_gear() -> void:
	InventoryService.add_stack(_s(&"pistol"))
	RaidService.deploy([_s(&"pistol")] as Array[ItemStack], ps)
	watch_signals(EventBus)
	GameState._process(421.0)
	assert_signal_emitted(EventBus, "flood_warning")
	GameState._process(300.0)
	assert_false(RaidService.in_raid)
	assert_false(GameState._running)
	assert_eq(ps.all_items().size(), 0)
	RaidService.extract(&"dock_fishmarket", ps)
	assert_eq(InventoryService.count_item(&"pistol"), 0)

func test_kept_kills_survive_death_and_reload() -> void:
	MissionService._states[&"hy_clear_yard"] = MissionService.State.AVAILABLE
	MissionService.accept(&"hy_clear_yard")
	RaidService.deploy(_none(), ps)
	EventBus.enemy_killed.emit(&"breaker_grunt", &"breaker")
	EventBus.enemy_killed.emit(&"breaker_grunt", &"breaker")
	RaidService.die(ps)
	_reload()
	assert_eq(MissionService.get_progress(&"hy_clear_yard", &"breaker_grunt"), 2)
	RaidService.deploy(_none(), ps)
	EventBus.enemy_killed.emit(&"breaker_grunt", &"breaker")
	EventBus.enemy_killed.emit(&"breaker_grunt", &"breaker")
	assert_eq(MissionService.get_state(&"hy_clear_yard"), MissionService.State.COMPLETED)

func test_relief_rules() -> void:
	EconomyService.cash = 500
	InventoryService.add_stack(_s(&"rifle"))
	assert_eq(RaidService.try_relief().size(), 0, "有步枪不发手枪")
	InventoryService.clear_warehouse()
	assert_eq(RaidService.try_relief().size(), 2)
	assert_eq(RaidService.try_relief().size(), 0, "不能连领")
