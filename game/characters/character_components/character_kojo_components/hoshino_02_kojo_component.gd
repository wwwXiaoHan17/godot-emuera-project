class_name Hoshino_02_KojoComponent extends AbstractKojoComponent

func kojo_function_morning():
	Era.show(Era.text("呜嘿~sensei，早上好呀~"))

func kojo_function_talk():
	await Era.screen(Era.text_wait("sensei"))
