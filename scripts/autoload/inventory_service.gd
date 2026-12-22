extends Node
var warehouse: Array[ItemStack] = []

func clear_warehouse() -> void:
	warehouse.clear()

func add_stack(stack: ItemStack) -> void:
	if stack == null or stack.count <= 0:
		return
	for s in warehouse:
		if s.data.id == stack.data.id and s.soulbound == stack.soulbound:
			var room: int = s.data.max_stack - s.count
			if room > 0:
				var take: int = mini(room, stack.count)
				s.count += take
				stack.count -= take
				if stack.count <= 0:
					return
	warehouse.append(stack)

func count_item(id: StringName) -> int:
	var total: int = 0
	for s in warehouse:
		if s.data.id == id:
			total += s.count
	return total

func count_item_soulbound(id: StringName, soulbound: bool) -> int:
	var total: int = 0
	for s in warehouse:
		if s.data.id == id and s.soulbound == soulbound:
			total += s.count
	return total

func remove_item(id: StringName, count: int, soulbound_filter: int = -1) -> int:
	var removed: int = 0
	var i: int = 0
	while i < warehouse.size() and removed < count:
		var s: ItemStack = warehouse[i]
		var match_sb: bool = soulbound_filter == -1 or (soulbound_filter == 1) == s.soulbound
		if s.data.id == id and match_sb:
			var take: int = mini(s.count, count - removed)
			s.count -= take
			removed += take
			if s.count <= 0:
				warehouse.remove_at(i)
				continue
		i += 1
	return removed

func can_deploy(loadout: Array[ItemStack]) -> bool:
	# 按“ID + soulbound”汇总后再比较，检查与扣除使用同一口径
	var need: Dictionary = {}
	for st in loadout:
		if st.count <= 0:
			return false
		var key: Array = [st.data.id, st.soulbound]
		need[key] = need.get(key, 0) + st.count
	for key in need:
		if count_item_soulbound(key[0], key[1]) < need[key]:
			return false
	return true


func deduct_loadout(loadout: Array[ItemStack]) -> bool:
	if not can_deploy(loadout):
		return false
	for st in loadout:
		var filter: int = 1 if st.soulbound else 0
		remove_item(st.data.id, st.count, filter)
	return true

func return_loadout(stacks: Array[ItemStack]) -> void:
	for st in stacks:
		add_stack(st)

func to_dict_array() -> Array:
	var out: Array = []
	for s in warehouse:
		out.append(s.to_dict())
	return out

func load_from_dict_array(arr: Array, db: Node) -> void:
	warehouse.clear()
	for d in arr:
		var st: ItemStack = ItemStack.from_dict(d, db)
		if st != null:
			warehouse.append(st)
