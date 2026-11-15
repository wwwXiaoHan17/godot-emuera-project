class_name SetFlagCommand
extends AbstractCommand
## 写全局 FLAG（Model 写一律走 Command）。

var key: StringName
var value: int


func _init(flag_key: StringName, flag_value: int) -> void:
	key = flag_key
	value = flag_value


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	if game == null:
		push_warning("SetFlagCommand：GameModel 没注册")
		return
	game.set_flag(key, value)
