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


func test_roundtrip() -> void:
	EconomyService.cash = 4200
	assert_true(SaveService.save())
	EconomyService.reset()
	assert_true(SaveService.load_profile())
	assert_eq(EconomyService.cash, 4200)


func test_atomic_write_no_tmp_left() -> void:
	assert_true(SaveService.save())
	assert_false(FileAccess.file_exists(SaveService.save_path + ".tmp"))
	assert_true(FileAccess.file_exists(SaveService.save_path))

func test_item_stack_roundtrip() -> void:
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(&"pistol")
	s.count = 1
	s.soulbound = true
	var back := ItemStack.from_dict(s.to_dict(), ItemDatabase)
	assert_not_null(back)
	assert_eq(back.data.id, &"pistol")
	assert_true(back.soulbound)

func test_unknown_item_skipped() -> void:
	var back: ItemStack = ItemStack.from_dict({"id": "does_not_exist", "count": 1}, ItemDatabase)
	assert_null(back)
	assert_push_error("unknown item id")
