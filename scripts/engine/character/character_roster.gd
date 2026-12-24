class_name CharacterRoster extends Resource
## 角色名册资源。
##
## 装着所有要进游戏的角色原型，在编辑器里拖拽维护，由 [CharacterUtility] 复制进角色表。

@export var characters: Array[Character] = []
