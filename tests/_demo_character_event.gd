extends AbstractEraEvent
## 角色系统演示。
##
## 覆盖生命组件、关系组件与称呼。[br]
## 按 F6 打开 tests/demo_character.tscn 运行。


func run() -> GDScript:
	_ensure_characters()
	var daughter := EraApp.game_model.find_character(&"daughter")
	var player := EraApp.game_model.find_character(&"player")
	if daughter == null or player == null:
		Era.show(Era.text("角色创建失败。"))
		await Era.wait_key()
		return null

	var health := daughter.get_component(HealthComponent) as HealthComponent
	var daughter_relations := daughter.get_component(RelationComponent) as RelationComponent
	var player_relations := player.get_component(RelationComponent) as RelationComponent

	while true:
		Era.clear()
		Era.show(Era.rule())
		Era.show(Era.text("角色系统（第 1 步）", Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
		Era.show(Era.rule())
		Era.show(Era.text("女儿：%s（默认称呼：%s）" % [daughter.display_name, daughter.call_name]))
		Era.show(Era.text("生命：%d / %d" % [health.value, health.max_value]))
		Era.show(Era.text("女儿对玩家好感：%d" % (
			daughter_relations.relation_to(&"player") if daughter_relations != null else 0
		)))
		Era.show(Era.text("玩家对女儿好感：%d" % (
			player_relations.relation_to(&"daughter") if player_relations != null else 0
		)))
		Era.show(Era.text("女儿称呼玩家：%s" % daughter.name_for(player)))
		Era.show(Era.rule())
		Era.show(Era.text("要做什么？"))
		Era.show(Era.btn("伤害女儿（生命 -10）", 0))
		Era.show(Era.btn("治疗女儿（生命 +10）", 1))
		Era.show(Era.btn("好感 +10", 2))
		Era.show(Era.btn("退出", 3))

		var picked: int = await Era.input()
		if picked == 3:
			break
		if picked == 0:
			health.hurt(10)
		elif picked == 1:
			health.heal(10)
		elif picked == 2 and daughter_relations != null:
			daughter_relations.add_relation(&"player", 10)

		Era.show(Era.text(
			"现在：生命 %d　好感 %d" % [
				health.value,
				daughter_relations.relation_to(&"player") if daughter_relations != null else 0,
			],
			Era.Style.ACCENT
		))
		await Era.wait_key()
	return null


## 第一次运行时建两个角色。以后换成 .tres 原型加 spawn。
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
	player.add_component(HealthComponent.new())
	var player_relations := RelationComponent.new()
	player.add_component(player_relations)
	player_relations.set_relation_to(&"daughter", 50)
	book.add(player)

	var daughter := Character.new()
	daughter.registry_str = &"daughter"
	daughter.display_name = "阿丽丝"
	daughter.call_name = "女儿"
	daughter.add_component(HealthComponent.new())
	var daughter_relations := RelationComponent.new()
	daughter.add_component(daughter_relations)
	daughter_relations.set_relation_to(&"player", 20)
	book.add(daughter)

	book.protagonist_id = &"player"
