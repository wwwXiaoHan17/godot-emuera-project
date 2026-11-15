class_name StartNewGameCommand
extends AbstractCommand
## 开始新游戏：装配角色表（CharacterUtility.ensure）并挂到 Model。
## 返回挂载好的 CharacterBook，供内容层读人。

func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var utility := get_utility(CharacterUtility.NAME) as CharacterUtility
	if game == null or utility == null:
		push_warning("StartNewGameCommand：GameModel 或 CharacterUtility 没注册")
		return null
	var book := utility.ensure(game.character_book)
	game.set_character_book(book)
	return book
