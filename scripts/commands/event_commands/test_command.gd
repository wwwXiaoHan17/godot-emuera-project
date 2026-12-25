class_name TestCommand extends AbstractEventCommand

func execute():
	var screen_system: ScreenSystem = get_system(ScreenSystem.NAME)
	
	screen_system.append(FluentUI.button().text("测试脱离VBoxContainer控制的组件").option(0, true))
	
	match await screen_system.wait_input():
		0: return ListCommand.new()
		
