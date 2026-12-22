extends AbstractEraEvent
## 校验用事件。
##
## 建一块格子后等动作项，并把编号与选中项写回测试角色的组件。[br]
## 供 tests/check_grid.gd 驱动。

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
		Era.grid(3)
			.child(Era.toggle("可选A", 0, true))
			.child(Era.toggle("可选B", 1, false))
			.child(Era.toggle("禁用C", 2, false, true))
			.child(Era.btn("确认", 9000))
	)

	var action: int = await Era.input()
	health.value = action
	for id in grid.get_selected():
		talent_flags.set_flag(StringName("selected_%d" % id), 1)
	return null
