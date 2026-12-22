extends Node
## 游戏入口。
##
## 启动时先从角色表资源装配角色表，再启动第一个事件。


func _ready() -> void:
	var book: CharacterBook = EraApp.character_utility.ensure(null)
	EraApp.game_model.set_character_book(book)
	Era.start(TitleEvent)
