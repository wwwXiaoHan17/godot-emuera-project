class_name LoadGameCommand
extends AbstractCommand
## LoadGameCommand, 读档命令（QFramework Command 层）
##
## execute() 经架构层读档并回灌 GameModel（成功时 apply_snapshot，
## 广播 [code]{kind: "snapshot"}[/code] 让订阅方整屏刷新）。
## [br][br]
## 用法：
## [codeblock]
## var result: Dictionary = await EraArchitecture.instance.send_command(LoadGameCommand.new(1))
## [/codeblock]
## 返回 [code]{ok: bool, state: GameSnapshot, error: String, warnings: Array[String]}[/code]。

## 目标存档槽位。
var slot := 1


func _init(slot: int = 1) -> void:
	self.slot = slot


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	return (get_utility(SaveUtility.NAME) as SaveUtility).load_into_model(slot, game)
