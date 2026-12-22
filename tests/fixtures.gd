class_name Fixtures
extends RefCounted

class ObjectiveStub:
	var type: int
	var target_id: StringName
	var count: int
	var requires_extraction: bool

class MissionStub:
	var id: StringName
	var objectives: Array = []
	var reward_money: int = 0
	var reward_items: Dictionary = {}
	var reward_unlocks: Array = []
	var reward_reputation: Dictionary = {}
	var prerequisite_missions: Array = []
	var min_reputation: Dictionary = {}

static func objective(type: int, target: StringName, count: int = 1, requires_ext: bool = true):
	var o := ObjectiveStub.new()
	o.type = type
	o.target_id = target
	o.count = count
	o.requires_extraction = requires_ext
	return o

static func mission(id: StringName, objectives: Array):
	var m := MissionStub.new()
	m.id = id
	m.objectives = objectives
	return m
