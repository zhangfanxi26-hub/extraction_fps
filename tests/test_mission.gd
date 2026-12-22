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


func _register_retrieve_mission() -> void:
	var m = Fixtures.mission(&"m_retrieve", [Fixtures.objective(0, &"med_box", 2)])
	MissionService.register_template(m)
	MissionService._states[&"m_retrieve"] = MissionService.State.AVAILABLE
	MissionService.accept(&"m_retrieve")

func test_extract_does_not_count_retrieve() -> void:
	_register_retrieve_mission()
	EventBus.player_extracted.emit(&"dock")
	assert_eq(MissionService.get_delivered(&"m_retrieve", &"med_box"), 0)
	assert_ne(MissionService.get_state(&"m_retrieve"), MissionService.State.COMPLETED)

func test_deliver_counts_and_deducts() -> void:
	_register_retrieve_mission()
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(&"med_box")
	s.count = 3
	InventoryService.add_stack(s)
	var actual := MissionService.deliver(&"m_retrieve", &"med_box", 3)
	assert_eq(actual, 2)
	assert_eq(InventoryService.count_item(&"med_box"), 1)
	assert_eq(MissionService.get_delivered(&"m_retrieve", &"med_box"), 2)

func test_deliver_batched() -> void:
	_register_retrieve_mission()
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(&"med_box")
	s.count = 1
	InventoryService.add_stack(s)
	assert_eq(MissionService.deliver(&"m_retrieve", &"med_box", 1), 1)
	var s2 := ItemStack.new()
	s2.data = ItemDatabase.get_item(&"med_box")
	s2.count = 1
	InventoryService.add_stack(s2)
	assert_eq(MissionService.deliver(&"m_retrieve", &"med_box", 1), 1)
	assert_eq(MissionService.get_state(&"m_retrieve"), MissionService.State.COMPLETED)

func test_interact_then_die_clears_progress() -> void:
	var m = Fixtures.mission(&"m_interact", [Fixtures.objective(4, &"terminal", 1)])
	MissionService.register_template(m)
	MissionService._states[&"m_interact"] = MissionService.State.AVAILABLE
	MissionService.accept(&"m_interact")
	EventBus.interaction_done.emit(&"terminal")
	assert_eq(MissionService.get_progress(&"m_interact", &"terminal"), 1)
	EventBus.player_died.emit()
	assert_eq(MissionService.get_progress(&"m_interact", &"terminal"), 0)
	EventBus.player_extracted.emit(&"dock")
	assert_ne(MissionService.get_state(&"m_interact"), MissionService.State.COMPLETED)

func test_eliminate_progress_preserved_on_death() -> void:
	var m = Fixtures.mission(&"m_kill", [Fixtures.objective(1, &"breaker_grunt", 4, false)])
	MissionService.register_template(m)
	MissionService._states[&"m_kill"] = MissionService.State.AVAILABLE
	MissionService.accept(&"m_kill")
	EventBus.enemy_killed.emit(&"breaker_grunt", &"breaker")
	EventBus.enemy_killed.emit(&"breaker_grunt", &"breaker")
	assert_eq(MissionService.get_progress(&"m_kill", &"breaker_grunt"), 2)
	EventBus.player_died.emit()
	assert_eq(MissionService.get_progress(&"m_kill", &"breaker_grunt"), 2)
