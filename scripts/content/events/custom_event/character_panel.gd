extends EraEvent
## CharacterPanel, 角色状态面板
##
## 用混合格子把女儿的组件值摆出来（天数/生命/体力/精力/好感/天赋）；
## 按钮直接调用组件方法，打印“现在”后按键重画，能直观看到组件数据变化。
## 面板内部用 while 保留局部变量循环；离开面板时才返回 DayStart。
## [br][br]
## [b]EasyEvent 联动（S4）[/b]：进入面板时订阅 GameModel 的类型化事件（day_changed 等），
## 回调只**标脏**（记录最近变更 kind 与次数），绝不在挂起的 [code]await[/code] 里
## 重入渲染；渲染循环开头消费脏标记，把外部模型变更显示成「外部变更」一行。
## 退出面板（返回 DayStart 前）注销订阅。

const DayStartPath := "res://scripts/content/events/custom_event/day_start.gd"


func run() -> GDScript:
	# 角色表由 new_game 统一装配；这里只取人。
	var daughter := EraApp.game_model.find_character(&"daughter")
	if daughter == null:
		Era.clear()
		Era.print("找不到女儿角色。", Era.Style.DANGER)
		await Era.wait_key()
		return null

	var game := EraApp.game_model as GameModel
	var life := daughter.get_component(LifeComponent) as LifeComponent
	var stamina := daughter.get_component(StaminaComponent) as StaminaComponent
	var energy := daughter.get_component(EnergyComponent) as EnergyComponent
	var relations := daughter.get_component(RelationComponent) as RelationComponent
	var talents := daughter.get_component(TalentListComponent) as TalentListComponent

	# 类型化事件联动：OrEvent 合并订阅只标脏（dirty 用字典当可变盒子），渲染循环开头消费；
	# 挂起期间的外部变更等下一轮渲染才上屏，不在 await 里重入。
	var dirty := {"flag": false, "count": 0}
	var on_state_changed := func(_payload = null) -> void:
		dirty["flag"] = true
		dirty["count"] = int(dirty["count"]) + 1
	var model_events: OrEvent = game.day_changed.or_event(game.flags_changed)\
		.or_event(game.character_book_changed).or_event(game.snapshot_applied)\
		.or_event(game.target_changed).or_event(game.protagonist_changed)
	var un: UnRegister = model_events.register(on_state_changed)
	# 组件数值变更链（R2）：同样只标脏，下一轮渲染显示「数值变更」行。
	var char_dirty := {"flag": false, "field": "", "old": "", "new": "", "count": 0}
	var on_character_changed := func(payload: Dictionary) -> void:
		char_dirty["flag"] = true
		char_dirty["field"] = str(payload.get("field", ""))
		char_dirty["old"] = str(payload.get("old", ""))
		char_dirty["new"] = str(payload.get("new", ""))
		char_dirty["count"] = int(char_dirty["count"]) + 1
	var char_un: UnRegister = game.character_changed_event.register(on_character_changed)

	while true:
		Era.clear()
		Era.print_rule()
		Era.print("角色状态：%s" % daughter.display_name, Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
		Era.print_rule()

		#region 角色状态表格
		await Era.screen(Era.grid(2).child([
			Era.cell("属性", Era.Style.DIM),
			Era.cell("数值", Era.Style.DIM, HORIZONTAL_ALIGNMENT_CENTER),
			Era.cell("天数"),
			Era.cell(str(game.day), Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER),
			Era.cell("生命"),
			Era.cell(str(life.value) if life != null else "—", Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER),
			Era.cell("体力"),
			Era.cell(str(stamina.value) if stamina != null else "—", Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER),
			Era.cell("精力"),
			Era.cell(str(energy.value) if energy != null else "—", Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER),
			Era.cell("对玩家好感"),
			Era.cell(str(relations.relation_to(&"player") if relations != null else 0), Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER),
			Era.cell("天赋"),
			Era.cell(talents.text() if talents != null else "无", Era.Style.NORMAL, HORIZONTAL_ALIGNMENT_CENTER),
		]))
		#endregion 角色状态表格

		Era.print_rule()
		# 消费脏标记：挂起期间累积的外部模型变更在这里报出来（然后清掉）。
		if dirty["flag"]:
			Era.print("外部变更（第 %d 次）" % int(dirty["count"]), Era.Style.DIM)
			dirty["flag"] = false
		# 消费组件数值变更链的脏标记（含面板自己的按钮改值，下一轮可见）。
		if char_dirty["flag"]:
			Era.print("数值变更：%s %s→%s（第 %d 次）" % [
				char_dirty["field"], char_dirty["old"], char_dirty["new"], char_dirty["count"],
			], Era.Style.DIM)
			char_dirty["flag"] = false
		Era.print("要改哪个？")
		Era.print_button("生命 -10", 0)
		Era.print_button("体力 -10", 1)
		Era.print_button("精力 -10", 2)
		Era.print_button("好感 +10", 3)
		Era.print_button("返回第 1 天", 4)

		var picked: int = await Era.input()
		if picked == 4:
			un.un_register()
			char_un.un_register()
			return load(DayStartPath) as GDScript
		if picked == 0 and life != null:
			await EraApp.send_command(HurtCharacterCommand.new(&"daughter", 10))
		elif picked == 1 and stamina != null:
			await EraApp.send_command(SpendStaminaCommand.new(&"daughter", 10))
		elif picked == 2 and energy != null:
			await EraApp.send_command(SpendEnergyCommand.new(&"daughter", 10))
		elif picked == 3 and relations != null:
			await EraApp.send_command(ChangeRelationCommand.new(&"daughter", &"player", 10))

		Era.print("现在：生命 %s　体力 %s　精力 %s　好感 %d" % [
			str(life.value) if life != null else "—",
			str(stamina.value) if stamina != null else "—",
			str(energy.value) if energy != null else "—",
			relations.relation_to(&"player") if relations != null else 0,
		], Era.Style.ACCENT)
		await Era.wait_key()
		# 按键后回到 while 顶部，保留本次事件的局部变量继续显示


	return null
