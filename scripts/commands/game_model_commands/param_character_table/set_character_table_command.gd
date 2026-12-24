class_name SetCharacterTableCommand extends AbstractCommand

var _table: CharacterTable

func _init(table: CharacterTable) -> void:
	_table = table

func execute():
	var game_model: GameModel = get_model(GameModel.NAME)
	game_model.character_table = _table
