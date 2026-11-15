class_name ChangeRelationCommand
extends AbstractCommand
## 改关系值（角色数据写一律走 Command）。

var from_id: StringName
var to_id: StringName
var delta: int


func _init(from_character: StringName, to_character: StringName, relation_delta: int) -> void:
	from_id = from_character
	to_id = to_character
	delta = relation_delta


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var character := game.find_character(from_id) if game != null else null
	if character == null:
		push_warning("ChangeRelationCommand：找不到角色「%s」" % from_id)
		return
	var relations := character.get_component(RelationComponent) as RelationComponent
	if relations == null:
		push_warning("ChangeRelationCommand：角色「%s」没有 RelationComponent" % from_id)
		return
	relations.add_relation(to_id, delta)
