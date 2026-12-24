class_name AsunaKojoComponent extends AbstractKojoComponent
## 明日奈口上。

func kojo_function_morning():
	EraApp.screen_system.append(FluentUI.label().text("早上好"))

func kojo_function_talk():
	EraApp.screen_system.append(FluentUI.label().text("你好"))
