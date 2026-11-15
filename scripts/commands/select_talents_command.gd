class_name SelectTalentsCommand
extends AbstractCommand
## 写角色天赋列表（角色数据写一律走 Command）。

var character_id: StringName
var talents: Array[StringName]


func _init(id: StringName, selected: Array[StringName]) -> void:
	character_id = id
	talents = selected


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var character := game.find_character(character_id) if game != null else null
	if character == null:
		push_warning("SelectTalentsCommand：找不到角色「%s」" % character_id)
		return
	var talent_component := character.get_component(TalentListComponent) as TalentListComponent
	if talent_component == null:
		push_warning("SelectTalentsCommand：角色「%s」没有 TalentListComponent" % character_id)
		return
	talent_component.set_talents(talents)
