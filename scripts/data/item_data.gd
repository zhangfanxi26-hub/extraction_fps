class_name ItemData
extends Resource
enum Category { LOOT, EQUIPMENT, QUEST_ITEM }
@export var id: StringName
@export var display_name: String = ""
@export var category: Category = Category.LOOT
@export var max_stack: int = 99
@export var base_value: int = 0  # price_unit 个的价格
@export var price_unit: int = 1
@export var ammo_type: StringName = &""
