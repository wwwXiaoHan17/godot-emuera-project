extends EraEvent
## TabPanelTest，页签块 + 面板块 + 横排段的调试事件（链式 builder 试点）
##
## 整屏用 Era 链式 builder 搭出来（Era.tabs / tab / panels / panel / hbox / text / btn），
## 最后由 Era.screen(...) 一次性提交；数据字典与命令式 begin_/end_ 管线完全一致。
## 同时验证两件事：
## - Era.btn 的 hide_number = true 时，按钮不显示 [编号] 前缀；
## - 页签里的按钮能让 Era.input() 返回编号：先点页签条切到有按钮的页签，再点按钮或按数字键。
## 隐藏页签里的按钮不参与这一轮 input（切过去之后才参与）。
## 返回值仍是 get_script()：等键结束后本事件重跑（Era.clear() 后重画一屏），循环语义与旧版一致。

func run(_context: EventContext) -> GDScript:
	Era.clear()
	await Era.screen(
		Era.tabs(20).child(
			Era.tab("     测试    ").child(
				Era.text("123")
			)
		).child(
			Era.tab("    测试2    ").child(
				Era.btn("按钮1", 1)
			)
		).child(
			Era.tab("    测试3    ").child(
				Era.btn("按钮1", 2)
			).child(
				Era.btn("按钮999", 999)
			)
		).child(
			Era.tab("    测试4    ").child(
				Era.panels().child(
					Era.panel(30, 25, 200, 450, 12).child(
						Era.text("信息面板", Era.Style.NORMAL, HORIZONTAL_ALIGNMENT_CENTER)
					).child(
						Era.hbox().child(
							Era.text("角色名字：")
						).child(
							Era.btn("寒", 0, HORIZONTAL_ALIGNMENT_LEFT, true)
						)
					).child(
						Era.hbox().child(
							Era.text("性  别：")
						).child(
							Era.btn("男", 2, HORIZONTAL_ALIGNMENT_LEFT, true))
						)
					).child(
						Era.panel(275, 25, 550, 450, 12).child(
							Era.text("123")
						)
					).child(
						Era.panel(855, 25, 200, 450, 12).child(
							Era.text("123")
						)
					)
				)
		)
	)

	var result: int = await Era.input()
	match result:
		1: Era.print("你好啊")
		999: Era.print("我不好")
	Era.print("input 返回：%d" % result, Era.Style.ACCENT)
	await Era.wait_key()
	return get_script() as GDScript
