class_name SetTargetCommand
extends AbstractCommand
## 设置当前交互对象（对标 Emuera TARGET，Model 写一律走 Command）。

var character: Character


func _init(target: Character = null) -> void:
	character = target


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	if game == null:
		push_warning("SetTargetCommand：GameModel 没注册")
		return
	game.set_target(character)
