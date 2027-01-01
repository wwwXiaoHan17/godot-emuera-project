class_name TestCommand extends AbstractEventCommand

class TestControlCommand extends AbstractEventCommand:
	func execute():
		var screen_system: ScreenSystem = get_system(ScreenSystem.NAME)
		screen_system.append(FluentUI.label().text("测试项目"))
		
		var control_builder = FluentUI.control().v_size_flags(Control.SIZE_EXPAND_FILL | Control.SIZE_MAXIMIZE).max_size(-1, 200)
		var panel = FluentUI.panel().size(300, 200)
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

class TestWaitCommand extends AbstractEventCommand:
	func execute():
		var screen_system: ScreenSystem = get_system(ScreenSystem.NAME)
		screen_system.append(FluentUI.label().text("123"))
		await screen_system.wait_key()
		screen_system.append(FluentUI.label().text("456"))
		await screen_system.wait_key()
		screen_system.append(FluentUI.label().text("789"))

class TestTextureRectCommand extends AbstractEventCommand:
	func execute():
		var screen_system: ScreenSystem = get_system(ScreenSystem.NAME)
		var control = FluentUI.control()
		var texture_rect = FluentUI.texture_rect().texture(load("res://assets/hoshino.png")).max_size(128, 128).position(12, 30).size(64, 64)
		
		control.child(texture_rect)
		screen_system.append(control)
		print("[Success] 创建节点成功")

class TestUICommand extends AbstractEventCommand:
	func execute():
		var screen_system: ScreenSystem = get_system(ScreenSystem.NAME)
		
		var h_box_container = FluentUI.hbox().v_size_flags(Control.SizeFlags.SIZE_EXPAND_FILL | Control.SizeFlags.SIZE_MAXIMIZE).max_size(-1, 800)
		var blank_1 = FluentUI.control().h_size_flags(Control.SizeFlags.SIZE_EXPAND_FILL).stretch_ratio(0.1)
		var left_panel = FluentUI.panel().h_size_flags(Control.SizeFlags.SIZE_EXPAND_FILL).stretch_ratio(0.2)
		var right_panel = FluentUI.panel().h_size_flags(Control.SizeFlags.SIZE_EXPAND_FILL).stretch_ratio(1)
		var blank_2 = FluentUI.control().h_size_flags(Control.SizeFlags.SIZE_EXPAND_FILL).stretch_ratio(0.1)
		
		var left_vbox = FluentUI.vbox()
		var right_vbox = FluentUI.vbox()
		
		var texture_rect = FluentUI.texture_rect().texture(load("res://assets/hoshino.png")).max_size(256, 256)
		
		screen_system.append(
			h_box_container.child([
				blank_1,
				left_panel.child(
					left_vbox.child([
						FluentUI.button().text("选项0").option(0),
						FluentUI.button().text("选项1").option(1),
						FluentUI.button().text("选项2").option(2),
						FluentUI.button().text("选项3").option(3),
						FluentUI.button().text("选项4").option(4),
					])
				),
				right_panel.child(
					right_vbox.child([
						texture_rect,
						FluentUI.label().text("123"),
						FluentUI.label().text("123"),
						FluentUI.label().text("123"),
						FluentUI.label().text("123"),
						FluentUI.label().text("123"),
					])
				),
				blank_2
			])
		)

func execute():
	var screen_system: ScreenSystem = get_system(ScreenSystem.NAME)
	
	screen_system.append(FluentUI.button().text("测试脱离VBoxContainer控制的组件").option(0, true))
	screen_system.append(FluentUI.button().text("测试wait系功能").option(1, true))
	screen_system.append(FluentUI.button().text("测试TextureRectBuilder功能").option(2, true))
	screen_system.append(FluentUI.button().text("实际UI场景搭建测试").option(3, true))

	match await screen_system.wait_input():
		0: return TestControlCommand.new()
		1: return TestWaitCommand.new()
		2: return TestTextureRectCommand.new()
		3: return TestUICommand.new()
