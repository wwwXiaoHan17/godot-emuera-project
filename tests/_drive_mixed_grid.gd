extends AbstractEraEvent
## 校验用事件。
##
## 搭一块混合格子后等输入，再把编号与选中项写回测试角色的组件。[br]
## 混合格子由文字格、选择项和动作项组成。[br]
## 供 tests/check_mixed_grid.gd 驱动。

func run() -> GDScript:
	var tester := Character.new()
	tester.registry_str = &"test_character"
	var health := HealthComponent.new()
	var talent_flags := FlagTableComponent.new()
	tester.add_component(health)
	tester.add_component(talent_flags)
	(EraApp.get_model(GameModel.NAME) as GameModel).character_book.add(tester)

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
	health.value = action
	for id in grid.get_selected():
		talent_flags.set_flag(StringName("selected_%d" % id), 1)
	return null
