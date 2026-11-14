extends EraEvent
## 校验用事件：混合格子（文字格 + 选择项 + 动作项）→ 写回测试角色的组件。

func run(context: EventContext) -> GDScript:
	var tester := Character.new()
	tester.id = &"test_character"
	var life := LifeComponent.new()
	var talents := TalentListComponent.new()
	tester.add_component(life)
	tester.add_component(talents)
	(EraArch.instance.get_model("Game") as GameModel).character_book.add(tester)

	Era.clear()
	var grid: Variant = Era.show(
		Era.grid(2)
			.child(Era.cell("标题甲", Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
			.child(Era.cell("标题乙", Era.Style.DIM, HORIZONTAL_ALIGNMENT_RIGHT))
			.child(Era.toggle("选项一", 0, false))
			.child(Era.toggle("选项二", 1, false, true))
			.child(Era.btn("确定", 9000))
	)

	var action: int = await Era.input()
	life.value = action
	var selected: Array[StringName] = []
	for id in grid.get_selected():
		selected.append(StringName(str(id)))
	talents.set_talents(selected)
	return null
