class_name EraCharacterRoster extends Resource
## 角色表资源。
##
## 装着所有要进游戏的角色原型，在编辑器里拖拽维护。[br]
## 启动时由 [CharacterUtility] 逐个 [method Character.spawn] 进角色表。

@export var characters: Array[Character] = []

## 后续可能会改成扫描res://game/characters/character_resources进行自动装配。
func _init() -> void:
	#var demo: Character = preload("res://game/characters/character_resources/id_00_player.tres")
	#self.characters.append(demo)
	pass	
