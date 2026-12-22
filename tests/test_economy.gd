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

func test_sell_price_by_category() -> void:
	assert_eq(EconomyService.sell_price(_stack(&"bandage", 2)), int(80 * 0.6) * 2)
	assert_eq(EconomyService.sell_price(_stack(&"pistol", 1)), int(800 * 0.5))
	assert_eq(EconomyService.sell_price(_stack(&"med_box", 1)), int(300 * 0.3))

func test_soulbound_refused_sale() -> void:
	var sb := _stack(&"pistol", 1, true)
	assert_eq(EconomyService.sell_price(sb), 0)
	assert_false(EconomyService.sell(sb))

func test_relief_no_weapon_under_880() -> void:
	EconomyService.cash = 500
	var out := EconomyService.compute_relief(false, 0)
	assert_eq(out.size(), 2)
	assert_eq(out[0].data.id, &"pistol")
	assert_eq(out[0].soulbound, true)
	assert_eq(out[1].data.id, &"ammo_pistol")
	assert_eq(out[1].count, 30)

func test_relief_no_weapon_above_880() -> void:
	EconomyService.cash = 900
	assert_eq(EconomyService.compute_relief(false, 0).size(), 0)

func test_relief_ammo_only() -> void:
	EconomyService.cash = 50
	var out := EconomyService.compute_relief(true, 0)
	assert_eq(out.size(), 1)
	assert_eq(out[0].data.id, &"ammo_pistol")

func test_relief_ammo_sufficient() -> void:
	EconomyService.cash = 50
	assert_eq(EconomyService.compute_relief(true, 40).size(), 0)
