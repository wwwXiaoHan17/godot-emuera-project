class_name SetCharacterNameCommand
extends AbstractCommand
## 改角色显示名（角色数据归 Model 管，Controller 写一律走 Command）。

var character_id: StringName
var display_name: String


func _init(id: StringName, name: String) -> void:
	character_id = id
	display_name = name


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var character := game.find_character(character_id) if game != null else null
	if character == null:
		push_warning("SetCharacterNameCommand：找不到角色「%s」" % character_id)
		return
	character.display_name = display_name
