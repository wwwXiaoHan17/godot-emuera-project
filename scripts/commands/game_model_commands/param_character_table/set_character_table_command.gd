class_name SetCharacterTableCommand extends AbstractCommand
## 替换角色表命令。
##
## 挂载新的 [member GameModel.character_table] 并发出 [member GameModel.character_table_changed]。[br]
## 换表后通过 [SetTargetCommand] 清空旧的当前交互目标。

var _table: CharacterTable


func _init(table: CharacterTable) -> void:
	_table = table


## 执行换表与目标清理，传 null 时忽略。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await EraApp.send_command(SetCharacterTableCommand.new(table))
## [/codeblock]
func execute():
	var game_model := get_model(GameModel.NAME) as GameModel
	
	if _table == null or game_model == null:
		return
	game_model.character_table = _table
	await architecture.send_command(SetTargetCommand.new(null))
	game_model.character_table_changed.trigger(game_model.character_table)
