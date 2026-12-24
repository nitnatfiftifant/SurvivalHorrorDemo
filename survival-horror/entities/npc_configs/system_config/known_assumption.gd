extends Resource
class_name KnownAssumption
# Отношение к предположению. Персонажи могут верить или нет в разные утверждения, и не важно, факт это или ложь

# Структура: уровень доверия[0 - считает ложью, 5 - считает истинной] и само удтверждение
@export var assumption: Assumption
@export_range(0, 5, 1) var confidence: int = 3
