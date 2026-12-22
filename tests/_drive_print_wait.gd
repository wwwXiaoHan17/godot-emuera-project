extends AbstractEraEvent
## 校验用事件。
##
## 用 text_wait 打印一行后等键。[br]
## 供 tests/check_print_wait.gd 驱动。

func run() -> GDScript:
	await Era.screen(Era.text_wait("等待行", Era.Style.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	Era.show(Era.text("按键后继续。"))
	await Era.wait_key()
	return null
