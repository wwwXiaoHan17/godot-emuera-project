class_name SetDayCommand
extends AbstractCommand
## 设置游戏天数（Model 写一律走 Command）。

var value: int


func _init(day: int = 1) -> void:
	value = day


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	if game == null:
		push_warning("SetDayCommand：GameModel 没注册")
		return
	game.set_day(value)
