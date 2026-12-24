class_name HoshinoKojoComponent extends AbstractKojoComponent
## 星野口上。

func kojo_function_morning():
	EraApp.screen.append(FluentUI.label().text("呜嘿~sensei，早上好呀~"))

func kojo_function_talk():
	EraApp.screen.append(FluentUI.label().text("sensei"))
	await EraApp.screen.wait_key()
