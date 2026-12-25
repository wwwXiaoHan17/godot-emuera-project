class_name AsunaKojoComponent extends AbstractKojoComponent
## 明日奈口上。

func kojo_function_morning():
	var screen := get_screen()
	screen.append(FluentUI.label().text("早上好"))

func kojo_function_talk():
	var screen := get_screen()
	screen.append(FluentUI.label().text("你好"))
