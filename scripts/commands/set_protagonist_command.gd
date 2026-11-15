class_name SetProtagonistCommand
extends AbstractCommand
## 改绑主角（写角色簿真源，Model 写一律走 Command）。

var id: StringName


func _init(protagonist_id: StringName) -> void:
	id = protagonist_id


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	if game == null:
		push_warning("SetProtagonistCommand：GameModel 没注册")
		return
	game.set_protagonist(id)
