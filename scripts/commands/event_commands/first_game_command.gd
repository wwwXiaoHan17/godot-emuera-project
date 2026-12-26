class_name FirstGameCommand
extends AbstractEventCommand
## 首次进入游戏命令。

func execute():
	var screen := get_system(ScreenSystem.NAME) as ScreenSystem
	var character_system := get_system(CharacterSystem.NAME) as CharacterSystem
	var game_model := get_model(GameModel.NAME) as GameModel
	
	screen.clear()

	screen.append(FluentUI.label().text("欢迎！这是你的首次游戏"))
	screen.append(FluentUI.label().text("第 %d 天" % game_model.day))
	screen.append(FluentUI.button().text("开始游戏").option(0))
	screen.append(FluentUI.button().text("保存进度并回标题").option(1))
	screen.append(FluentUI.button().text("返回标题").option(2))

	match await screen.wait_input():
		0:
			await character_system.play_kojo_morning(&"Asuna")
			await architecture.send_command(SetFlagCommand.new(&"started", 1))

			screen.append(FluentUI.button().text("回标题").option(0))
			
			match await screen.wait_input():
				0: return TitleCommand.new()
		1:
			var save_utility := get_utility(SaveUtility.NAME) as SaveUtility
			save_utility.save_game(1)
			return TitleCommand.new()
		2:
			return TitleCommand.new()
	return null
