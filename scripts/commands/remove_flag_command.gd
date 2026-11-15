class_name RemoveFlagCommand
extends AbstractCommand
## 删全局 FLAG（Model 写一律走 Command）。

var key: StringName


func _init(flag_key: StringName) -> void:
	key = flag_key


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	if game == null:
		push_warning("RemoveFlagCommand：GameModel 没注册")
		return
	game.remove_flag(key)
