class_name PlayerState
extends Node
var hp: int = 100
var max_hp: int = 100
var position: Vector3 = Vector3.ZERO
var current_weapon_id: StringName = &""
var inventory: Array[ItemStack] = []

func add_item(stack: ItemStack) -> void:
	for s in inventory:
		if s.data.id == stack.data.id and s.soulbound == stack.soulbound:
			var room := s.data.max_stack - s.count
			if room > 0:
				var take: int = mini(room, stack.count)
				s.count += take
				stack.count -= take
				if stack.count <= 0:
					return
	stack.count = max(1, stack.count)
	inventory.append(stack)

func all_items() -> Array[ItemStack]:
	return inventory.duplicate()

func clear() -> void:
	inventory.clear()
