class_name ListCommand extends AbstractEventCommand

func execute():
	
	var screen_system: ScreenSystem = get_system(ScreenSystem.NAME)
	screen_system.append(FluentUI.label().text("测试项目"))
	
	var control_builder = FluentUI.control().size_flags_vertical(Control.SIZE_EXPAND_FILL + Control.SIZE_MAXIMIZE).custom_maximum_size(-1, 200)
	var panel = FluentUI.panel().position(100, 100).size(300, 180)
	var vbox = FluentUI.vbox()
	vbox.child(FluentUI.label().text("123"))
	vbox.child(FluentUI.label().text("123"))
	vbox.child(FluentUI.label().text("123"))
	vbox.child(FluentUI.label().text("123"))
	vbox.child(FluentUI.label().text("123"))
	
	panel.child(vbox)
	control_builder.child(panel)
	screen_system.append(control_builder)
	
	screen_system.append(FluentUI.label().text("123"))
	return
