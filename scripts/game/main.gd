extends Node
## 游戏入口。
##
## 启动时装配角色表，再启动标题命令流程。

func _ready() -> void:
	var character_table: CharacterTable = CharacterUtility.new().build_table()
	EraApp.send_command(SetCharacterTableCommand.new(character_table))
	
	EraApp.send_command(TitleCommand.new())
