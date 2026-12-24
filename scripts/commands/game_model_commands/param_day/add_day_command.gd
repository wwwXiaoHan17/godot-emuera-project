class_name AddDayCommand extends AbstractCommand

var _value: int

func _init(value: int) -> void:
	assert(value >= 0, "天数数值不应该为负数")
	_value = value
		
	
func execute():
	var game_model: GameModel = get_model(GameModel.NAME)
	game_model.day += _value
	game_model.day_changed.trigger(game_model.day)
	
