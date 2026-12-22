class_name ObjectiveData
extends Resource
enum Type { RETRIEVE, ELIMINATE, EXTRACT, EXPLORE, INTERACT }
@export var type: Type
@export var target_id: StringName
@export var count: int = 1
@export var requires_extraction: bool = true
