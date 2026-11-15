class_name SetCharacterAgeCommand
extends AbstractCommand
## 改角色年龄（AgeComponent.set_value，角色数据写一律走 Command）。

var character_id: StringName
var age: int


func _init(id: StringName, character_age: int) -> void:
	character_id = id
	age = character_age


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var character := game.find_character(character_id) if game != null else null
	if character == null:
		push_warning("SetCharacterAgeCommand：找不到角色「%s」" % character_id)
		return
	var age_component := character.get_component(AgeComponent) as AgeComponent
	if age_component == null:
		push_warning("SetCharacterAgeCommand：角色「%s」没有 AgeComponent" % character_id)
		return
	age_component.set_value(age)
