extends EraEvent

func run(_context: EventContext) -> GDScript:
	# 使用链式调用完成UI创建
	await Era.screen([
		Era.text("这是我使用Chain-string方式编写的事件"),
		Era.text("尝试在链式和Era的面向过程写法中，找出一个更好的方法"),
		Era.text("目前Chain-string写法过于繁琐"),
		Era.text("而Era的面向过程写法更加舒服"),
		Era.text("但是Era的begin_和end_写法更加的难看"),
		Era.text_wait("123"),

		Era.panels().child([
			Era.panel(25, 30, 400, 200, 10).child([
				Era.text("其实，也没方便到哪。"),
				Era.text("还是Python的Flet库的链式调用更加舒服"),
				Era.text("甚至这种写法还没有Era.print_await()写法"),
			]),
			Era.panel(600, 30, 400, 80, 5).child([
				Era.text("测试"),
				Era.btn("测试按钮", 1),
			]),
		]),
	])

	Era.print("四不留")
	return
