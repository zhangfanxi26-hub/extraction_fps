extends GutTest
# 弹药的 base_value 是整盒价（GDD：手枪/步枪 30 发，霰弹 12 发）

func _s(id: StringName, n: int) -> ItemStack:
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(id)
	s.count = n
	return s

func test_ammo_is_priced_per_box() -> void:
	assert_eq(EconomyService.sell_price(_s(&"ammo_rifle", 90)), 270)
	assert_eq(EconomyService.sell_price(_s(&"ammo_pistol", 30)), 48)
	assert_eq(EconomyService.sell_price(_s(&"ammo_shell", 12)), 90)
