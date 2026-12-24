class_name FirstGameCommand
extends AbstractEventCommand
## 首次进入游戏命令。

func execute():
	var screen := get_system(ScreenSystem.NAME)
	var game_model := get_model(GameModel.NAME)
	
	screen.clear()

	screen.append(FluentUI.label().text("欢迎！这是你的首次游戏"))
	screen.append(FluentUI.label().text("第 %d 天" % game_model.day))
	screen.append(FluentUI.button().text("开始游戏").option(0))
	screen.append(FluentUI.button().text("保存进度并回标题").option(1))
	screen.append(FluentUI.button().text("返回标题").option(2))

	match await screen.wait_input():
		0:
			var asuna: Character  = await EraApp.send_query(FindCharacterQuery.new("asuna"))
			var kojo := asuna.get_component(AbstractKojoComponent) as AbstractKojoComponent if asuna != null else null
			
			if kojo != null: await kojo.kojo_function_morning()
			
			game_model.set_flag(&"started", 1)
			
			screen.append(FluentUI.button().text("回标题").option(0))
			await screen.wait_input()
			return TitleCommand.new()
		1:
			EraApp.save_utility.save_game(1)
			return TitleCommand.new()
		2:
			return TitleCommand.new()
	return null
