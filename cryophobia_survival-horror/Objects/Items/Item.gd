@abstract class_name Item extends Resource

# Имя и описание предмета в инвенторе
@export var name_item:String="Item"
@export var description_item:String="Item Description"
# Спрайт предмета в инветоре
@export var image:Texture2D
# Моделька предмета в мире, используется для представления предмета в пространстве игры
@export var model:PackedScene

@abstract func use() -> void
@abstract func combine() -> void

func drop():
	print(name_item + str(" выбросли из инветаря"))
	print("Правда он просто пропадает, пока что")
