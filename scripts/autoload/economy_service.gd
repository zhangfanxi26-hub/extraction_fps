extends Node
var cash: int = 1000
const SELL_RATIO := {ItemData.Category.LOOT: 0.6, ItemData.Category.EQUIPMENT: 0.5, ItemData.Category.QUEST_ITEM: 0.3}
const RELIEF_GUN_THRESHOLD := 880
const RELIEF_AMMO_THRESHOLD := 80
const PISTOL_AMMO_BUNDLE := 30
const PISTOL_ID := &"pistol"
const PISTOL_AMMO_ID := &"ammo_pistol"

func reset() -> void:
	cash = 1000

func sell_price(stack: ItemStack) -> int:
	if stack == null or stack.soulbound:
		return 0
	return _value_of(stack.data, stack.count)


# 按整堆计算后再取整，避免单发价格被抹成 0
func _value_of(data: ItemData, count: int) -> int:
	var ratio: float = SELL_RATIO.get(data.category, 0.5)
	return int(floor(data.base_value * ratio * count / data.price_unit))


func sell(stack: ItemStack) -> bool:
	if stack == null or stack.soulbound or stack.count <= 0:
		return false
	var owned: int = InventoryService.count_item_soulbound(stack.data.id, false)
	var actual: int = mini(stack.count, owned)
	var price: int = _value_of(stack.data, actual)
	if price <= 0:
		return false
	InventoryService.remove_item(stack.data.id, actual, 0)
	cash += price
	SaveService.save()
	return true


func can_afford(amount: int) -> bool:
	return cash >= amount

func compute_relief(
	has_pistol: bool, pistol_ammo: int, has_other_weapon: bool = false
) -> Array[ItemStack]:
	var out: Array[ItemStack] = []
	if not has_pistol and not has_other_weapon and cash < RELIEF_GUN_THRESHOLD:
		out.append(_make_stack(PISTOL_ID, 1))
		out.append(_make_stack(PISTOL_AMMO_ID, PISTOL_AMMO_BUNDLE))
	elif has_pistol and pistol_ammo < PISTOL_AMMO_BUNDLE and cash < RELIEF_AMMO_THRESHOLD:
		out.append(_make_stack(PISTOL_AMMO_ID, PISTOL_AMMO_BUNDLE))
	return out

func _make_stack(id: StringName, count: int) -> ItemStack:
	var s := ItemStack.new()
	s.data = ItemDatabase.get_item(id)
	s.count = count
	s.soulbound = true
	return s
