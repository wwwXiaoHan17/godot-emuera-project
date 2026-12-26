extends Node
## 游戏入口。
##
## 启动时挂载名册角色表，再启动标题命令流程。

func _ready() -> void:
	
	var character_system: CharacterSystem = EraApp.get_system(CharacterSystem.NAME)
	var character_table: CharacterTable = character_system.build_table()

	await EraApp.send_command(SetCharacterTableCommand.new(character_table))

	EraApp.begin_first_command(TitleCommand.new())
