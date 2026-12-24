class_name FindCharacterQuery extends AbstractQuery

var _id: StringName

func _init(id: StringName) -> void:
	_id = id

func do():
	var game_model: GameModel = get_model(GameModel.NAME)
	if game_model.character_table == null:
		return null
	return game_model.character_table.find(_id)
