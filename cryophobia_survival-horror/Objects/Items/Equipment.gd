@abstract class_name Equipment extends Item
# Абстрактный класс определяющий данные экипировки, логику и механику реализовывать
# в другом месте

# Слот в который помещается предмет
@export_enum("Head", "Body", "Weapon") var slot

func use():
	pass

func combine():
	pass
