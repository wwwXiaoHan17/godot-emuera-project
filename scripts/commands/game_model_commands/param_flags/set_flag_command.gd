class_name SetFlagCommand extends AbstractCommand

var _key: StringName
var _value: int

func _init(key: StringName, value: int) -> void:
	_key = key
	_value = value
	
func execute():
	var game_model: GameModel = get_model(GameModel.NAME)
	game_model.flags[_key] = _value
	game_model.flags_changed.trigger(_key)
