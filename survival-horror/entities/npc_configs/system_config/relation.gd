extends Resource
class_name Relation
# Ресурс отношение персонажа к другому персонажу

@export_range(-100, 100, 1) var trust :int= 0
@export_range(-100, 100, 1) var trust_scale:int= 0
@export_range(-100, 100, 1) var love_hate_scale:int= 0

enum TYPES_WORK_RELATION {
	colleague,
	boss,
	subordinate,
}
enum TYPES_EMOTIONAL_RELATION {
	indifference,
	lover,
	relative,
	rival,
	friend,
}

@export var work_relation:TYPES_WORK_RELATION = TYPES_WORK_RELATION.colleague
@export var emotional_relation:TYPES_EMOTIONAL_RELATION = TYPES_EMOTIONAL_RELATION.indifference
