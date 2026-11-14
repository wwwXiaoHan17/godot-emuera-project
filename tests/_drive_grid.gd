extends EraEvent
## 校验用事件：建一块格子，等动作项，然后写回测试角色的组件。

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
		Era.grid(3)
			.child(Era.toggle("可选A", 0, true))
			.child(Era.toggle("可选B", 1, false))
			.child(Era.toggle("禁用C", 2, false, true))
			.child(Era.btn("确认", 9000))
	)

	var action: int = await Era.input()
	life.value = action
	var selected: Array[StringName] = []
	for id in grid.get_selected():
		selected.append(StringName(str(id)))
	talents.set_talents(selected)
	return null
