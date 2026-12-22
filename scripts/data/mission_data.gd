class_name MissionData
extends Resource
@export var id: StringName
@export var faction_id: StringName
@export var title_key: String
@export var briefing_key: String
@export var completion_key: String
@export var objectives: Array[ObjectiveData] = []
@export var reward_money: int = 0
@export var reward_items: Dictionary = {}
@export var reward_unlocks: Array[StringName] = []
@export var reward_reputation: Dictionary = {}
@export var prerequisite_missions: Array[StringName] = []
@export var min_reputation: Dictionary = {}
