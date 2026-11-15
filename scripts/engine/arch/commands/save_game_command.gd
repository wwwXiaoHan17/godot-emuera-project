class_name SaveGameCommand
extends AbstractCommand
## SaveGameCommand, 存档命令（QFramework Command 层）
##
## execute() 经架构层取 GameModel，转调 SaveUtility 落盘（内部 to_snapshot 取数）。
## [br][br]
## 用法（send_command 会把 execute 的返回值原样传回）：
## [codeblock]
## var result: Dictionary = await EraArchitecture.instance.send_command(SaveGameCommand.new(1))
## [/codeblock]
## 返回 [code]{ok: bool, path: String, error: String}[/code]。

## 目标存档槽位。
var slot := 1


func _init(slot: int = 1) -> void:
	self.slot = slot


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	return (get_utility(SaveUtility.NAME) as SaveUtility).save_model(slot, game)
