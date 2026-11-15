class_name SetCharacterBookCommand
extends AbstractCommand
## 整表挂载角色簿（Model 写一律走 Command）。

var book: CharacterBook


func _init(character_book: CharacterBook) -> void:
	book = character_book


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	if game == null:
		push_warning("SetCharacterBookCommand：GameModel 没注册")
		return
	game.set_character_book(book)
