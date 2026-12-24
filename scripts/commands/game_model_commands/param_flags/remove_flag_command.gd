class_name RemoveFlagCommand extends AbstractCommand

var _key: StringName

func _init(key: StringName) -> void:
	_key = key
	
func execute():
	var game_model: GameModel = get_model(GameModel.NAME)
	game_model.flags.erase(_key)
	game_model.flags_changed.trigger(_key)
