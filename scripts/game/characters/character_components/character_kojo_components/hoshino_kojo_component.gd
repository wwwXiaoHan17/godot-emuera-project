class_name HoshinoKojoComponent extends AbstractKojoComponent
## 星野口上。

func kojo_function_morning():
	var screen := get_screen()
	screen.append(FluentUI.label().text("呜嘿~sensei，早上好呀~"))

func kojo_function_talk():
	var screen := get_screen()
	screen.append(FluentUI.label().text("sensei"))
	await screen.wait_key()
