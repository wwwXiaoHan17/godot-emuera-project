class_name FirstGameEvent extends AbstractEraEvent

func run():
	Era.clear()
	
	await Era.screen([
		Era.text("欢迎！这是你的首次游戏"),
		Era.btn("开始游戏", 0),
		Era.btn("扮演模式", 1)
	])
	
	match await Era.input():
		0:
			return Era.panel(0, 100, 100, 380, 11).build()
		1:
			Era.show(Era.text("扮演模式还在开发中.."))
	return null
