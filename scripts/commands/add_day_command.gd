class_name AddDayCommand
extends AbstractCommand
## 天数前进（Model 写一律走 Command）。

var count: int


func _init(days: int = 1) -> void:
	count = days


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	if game == null:
		push_warning("AddDayCommand：GameModel 没注册")
		return
	game.add_day(count)
