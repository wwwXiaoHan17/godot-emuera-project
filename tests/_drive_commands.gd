extends AbstractEraEvent
## 校验用事件。
##
## 覆盖打印、分割线、空行、按钮、等待选择、改角色组件与等任意键。[br]
## 供 tests/check_era_commands.gd 驱动。

func run() -> GDScript:
	var tester := Character.new()
	tester.registry_str = &"test_character"
	tester.add_component(HealthComponent.new())
	(EraApp.get_model(GameModel.NAME) as GameModel).character_book.add(tester)

	Era.show(Era.text("第一行"))
	Era.show(Era.text("红字", Era.Style.DANGER))
	Era.show(Era.rule())
	Era.show(Era.gap())
	Era.show(Era.btn("甲", 0))
	Era.show(Era.btn("乙", 1))

	var picked: int = await Era.input()
	Era.show(Era.text("选了 %d" % picked))
	var life := tester.get_component(HealthComponent) as HealthComponent
	life.value = 7 if picked == 0 else 8

	await Era.wait_key()
	return null
