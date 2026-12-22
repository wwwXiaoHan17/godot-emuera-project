extends AbstractEraEvent
## 角色系统演示。
##
## 用 .tres 原型搭多角色关系矩阵。[br]
## 按 F6 打开 tests/demo_relations.tscn 运行。


func run() -> GDScript:
	_ensure_characters()
	var player := EraApp.game_model.find_character(&"player")
	var daughter := EraApp.game_model.find_character(&"daughter")
	var maid := EraApp.game_model.find_character(&"maid")
	if player == null or daughter == null or maid == null:
		Era.show(Era.text("角色创建失败。"))
		await Era.wait_key()
		return null

	var player_relations := player.get_component(RelationComponent) as RelationComponent
	var daughter_relations := daughter.get_component(RelationComponent) as RelationComponent
	var characters: Array[Character] = [player, daughter, maid]

	while true:
		Era.clear()
		Era.show(Era.rule())
		Era.show(Era.text("多角色关系矩阵（第 2 步）", Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
		Era.show(Era.rule())

		# 矩阵的行是谁、列是对谁，用链式格子搭纯文字格
		var matrix := Era.grid(4)
		matrix.child(Era.cell("关系", Era.Style.DIM))
		for character in characters:
			matrix.child(Era.cell(character.display_name, Era.Style.DIM, HORIZONTAL_ALIGNMENT_CENTER))
		for row in characters:
			matrix.child(Era.cell(row.display_name, Era.Style.DIM))
			var row_relations := row.get_component(RelationComponent) as RelationComponent
			for column_character in characters:
				var value: int = row_relations.relation_to(column_character.registry_str) if row_relations != null else 0
				var style := Era.Style.NORMAL if value > 0 else Era.Style.DIM
				matrix.child(Era.cell(str(value), style, HORIZONTAL_ALIGNMENT_CENTER))
		Era.show(matrix)

		Era.show(Era.text("女儿称呼玩家：%s" % daughter.name_for(player)))
		Era.show(Era.text("女仆称呼女儿：%s" % maid.name_for(daughter)))
		Era.show(Era.rule())
		Era.show(Era.text("要做什么？"))
		Era.show(Era.btn("女儿对玩家好感 +10", 0))
		Era.show(Era.btn("玩家对女儿好感 +10", 1))
		Era.show(Era.btn("让女儿叫玩家“爸爸”", 2))
		Era.show(Era.btn("退出", 3))

		var picked: int = await Era.input()
		if picked == 3:
			break
		if picked == 0 and daughter_relations != null:
			daughter_relations.add_relation(&"player", 10)
		elif picked == 1 and player_relations != null:
			player_relations.add_relation(&"daughter", 10)
		elif picked == 2 and daughter_relations != null:
			daughter_relations.set_callname_for(&"player", "爸爸")

		Era.show(Era.text("现在：女儿→玩家 %d　玩家→女儿 %d　女儿称呼玩家：%s" % [
			daughter_relations.relation_to(&"player") if daughter_relations != null else 0,
			player_relations.relation_to(&"daughter") if player_relations != null else 0,
			daughter.name_for(player),
		], Era.Style.ACCENT))
		await Era.wait_key()
	return null


## 第一次运行时在代码里构造三个角色，供关系矩阵演示用。
func _ensure_characters() -> void:
	var book := (EraApp.get_model(GameModel.NAME) as GameModel).character_book
	if book == null:
		book = CharacterBook.new()
		EraApp.game_model.set_character_book(book)
	if book.find(&"player") != null:
		return

	var player := Character.new()
	player.registry_str = &"player"
	player.display_name = "你"
	player.call_name = "你"
	var player_relations := RelationComponent.new()
	player_relations.set_relation_to(&"daughter", 50)
	player.add_component(player_relations)
	book.add(player)

	var daughter := Character.new()
	daughter.registry_str = &"daughter"
	daughter.display_name = "阿丽丝"
	daughter.call_name = "女儿"
	var daughter_relations := RelationComponent.new()
	daughter_relations.set_relation_to(&"player", 20)
	daughter.add_component(daughter_relations)
	book.add(daughter)

	var maid := Character.new()
	maid.registry_str = &"maid"
	maid.display_name = "小梅"
	maid.call_name = "梅姐"
	var maid_relations := RelationComponent.new()
	maid_relations.set_relation_to(&"daughter", 30)
	maid.add_component(maid_relations)
	book.add(maid)
	book.protagonist_id = &"player"
