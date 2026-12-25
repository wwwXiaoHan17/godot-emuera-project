class_name SetTargetCommand extends AbstractCommand
## 设置当前交互目标命令。
##
## 修改 [member GameModel.current_target] 并在目标实际变化时发出 [member GameModel.target_changed]。

var _character: Character


func _init(character: Character) -> void:
	_character = character


## 执行目标修改，目标与当前值相同时不重复通知，传 null 表示清空目标。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await EraApp.send_command(SetTargetCommand.new(character_system.find(&"Asuna")))
## [/codeblock]
func execute():
	var game_model := get_model(GameModel.NAME) as GameModel
	if game_model == null or game_model.current_target == _character:
		return
	game_model.current_target = _character
	game_model.target_changed.trigger(game_model.current_target)
