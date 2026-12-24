class_name GetFlagQuery extends AbstractQuery

var _key: StringName
var _default: int

func _init(key: StringName, default: int = 0) -> void:
	_key = key
	_default = default

func do():
	var game_model: GameModel = get_model(GameModel.NAME)
	return int(game_model.flags.get(_key, _default))
