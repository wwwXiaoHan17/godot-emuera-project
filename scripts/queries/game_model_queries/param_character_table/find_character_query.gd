class_name FindCharacterQuery extends AbstractQuery
## 按编号查询角色，具体查找由 [CharacterSystem.find] 处理。

var _id: StringName


func _init(id: StringName) -> void:
	_id = id


func do():
	var character_system := get_system(CharacterSystem.NAME) as CharacterSystem
	return character_system.find(_id)
