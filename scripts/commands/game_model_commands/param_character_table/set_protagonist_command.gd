class_name SetProtagonistCommand extends AbstractCommand
## 修改主角编号命令。
##
## 通过当前角色表的 [method CharacterTable.set_protagonist] 校验存在性并改绑主角。

var _id: StringName


func _init(id: StringName) -> void:
	_id = id


## 执行主角改绑，角色不存在时由角色表告警并保持原主角。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await EraApp.send_command(SetProtagonistCommand.new(&"player"))
## [/codeblock]
func execute():
	var game_model := get_model(GameModel.NAME) as GameModel
	if game_model == null or game_model.character_table == null:
		return
	game_model.character_table.set_protagonist(_id)
