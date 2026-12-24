@abstract class_name Item extends Resource
"""
Общий для всех предметов интерфейс для взаимодействия.
Разные предметы могут иметь разные свойства, но должны иметь один интерфейс
"""

# Имя и описание предмета в инвенторе
@export var name_item:String="Item"
@export var description_item:String="Item Description"
# Спрайт предмета в инветоре
@export var image:Texture2D = preload("res://icon.svg")
# Моделька предмета в мире, используется для представления предмета в пространстве игры
@export var instance:PackedScene
@export var amount:int=1
