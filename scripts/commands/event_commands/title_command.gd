class_name TitleCommand
extends AbstractEventCommand
## 标题屏命令。
##
## 使用 QFramework 的 FluentUI 搭建标题界面，选择开始后接力 [FirstGameCommand]。

const ART_COLOR := Color("c02f45")
const ART_LINES := [
	"███████╗██████╗  █████╗        ██████╗  █████╗ ██╗   ██╗ ██████╗ ██╗  ██╗████████╗███████╗██████╗",
	" ██╔════╝██╔══██╗██╔══██╗       ██╔══██╗██╔══██╗██║   ██║██╔════╝ ██║  ██║╚══██╔══╝██╔════╝██╔══██╗",
	" █████╗  ██████╔╝███████║       ██║  ██║███████║██║   ██║██║  ███╗███████║   ██║   █████╗  ██████╔╝",
	" ██╔══╝  ██╔══██╗██╔══██║       ██║  ██║██╔══██║██║   ██║██║   ██║██╔══██║   ██║   ██╔══╝  ██╔══██╗",
	" ███████╗██║  ██║██║  ██║       ██████╔╝██║  ██║╚██████╔╝╚██████╔╝██║  ██║   ██║   ███████╗██║  ██║",
	" ╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝       ╚═════╝ ╚═╝  ╚═╝ ╚═════╝  ╚═════╝ ╚═╝  ╚═╝   ╚═╝   ╚══════╝╚═╝  ╚═╝",
]


func execute():
	var screen_system := EraApp.get_system(ScreenSystem.NAME) as ScreenSystem

	screen_system.clear()
	screen_system.append(FluentUI.vbox().min_size(0, 60))
	screen_system.append(FluentUI.h_separator())
	
	for line in ART_LINES:
		screen_system.append(FluentUI.label().text(line).color(ART_COLOR).align(HORIZONTAL_ALIGNMENT_CENTER))
	screen_system.append(FluentUI.vbox().min_size(0, 16))

	var buttons := FluentUI.vbox().separation(4)
	
	buttons.child(FluentUI.button().text("⬡ START          ").option(0, false).align(HORIZONTAL_ALIGNMENT_CENTER))
	buttons.child(FluentUI.button().text("⬡ CONTINUE       ").option(1, false).align(HORIZONTAL_ALIGNMENT_CENTER))
	buttons.child(FluentUI.button().text("⬡ ABOUT THIS GAME").option(2, false).align(HORIZONTAL_ALIGNMENT_CENTER))
	buttons.child(FluentUI.button().text("⬡ TEST           ").option(3, false).align(HORIZONTAL_ALIGNMENT_CENTER))
	
	screen_system.append(buttons)
	screen_system.append(FluentUI.h_separator())

	match await screen_system.wait_input():
		0:
			return FirstGameCommand.new()
		1:
			var result: Dictionary = await architecture.send_command(LoadGameCommand.new(1))
			if bool(result.get("ok", false)):
				return FirstGameCommand.new()
			screen_system.append(FluentUI.label().text(str(result.get("error", "读档失败"))).color(ScreenSystem.PALETTE.danger))
			await screen_system.wait_key()
			return TitleCommand.new()
		2:
			screen_system.append(FluentUI.label().text("这是一个使用 Godot 与 QFramework 制作的文字游戏实验项目。"))
			await screen_system.wait_key()
			return TitleCommand.new()
		3:
			return TestCommand.new()
	return null
