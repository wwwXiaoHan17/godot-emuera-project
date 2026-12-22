extends Node
## 校验 ButtonRow 与 RuleRow 两个行部件。
##
## ButtonRow 覆盖自动编号、对齐、不抢焦点、picked 信号，以及失效后不能再点。[br]
## RuleRow 按自己的宽度重复符号，宽度拿不到时退回固定字数。[br]
## 成功时打印 CHECK OK 并退出码 0，失败时打印 CHECK FAIL 并退出码 1。

const ButtonRowScene := preload("res://scripts/engine/ui/rows/button_row.tscn")
const RuleRowScene := preload("res://scripts/engine/ui/rows/rule_row.tscn")


func _ready() -> void:
	var failures: Array[String] = []

	# ---------- ButtonRow ----------
	var button: Button = ButtonRowScene.instantiate()
	add_child(button)
	button.setup("开始游戏", 0, HORIZONTAL_ALIGNMENT_LEFT)

	if button.text != "[0] 开始游戏":
		failures.append("按钮编号前缀不对：%s" % button.text)
	if not button.flat:
		failures.append("按钮应该是平的（flat）")
	if button.focus_mode != Control.FOCUS_NONE:
		failures.append("按钮不应该抢键盘焦点")
	if button.alignment != HORIZONTAL_ALIGNMENT_LEFT:
		failures.append("按钮文字对齐没生效")

	var received: Array[int] = []
	button.picked.connect(func(id: int) -> void: received.append(id))
	button.pressed.emit()
	if received != [0]:
		failures.append("picked 信号没收到 id 0，收到：%s" % str(received))

	button.make_inert()
	if not button.disabled:
		failures.append("make_inert() 后按钮应 disabled")
	if not is_equal_approx(button.modulate.a, 0.45):
		failures.append("make_inert() 后按钮应变暗")

	# ---------- RuleRow ----------
	var rule: Label = RuleRowScene.instantiate()
	add_child(rule)

	rule.setup("╍")
	if rule.text.length() <= 0:
		failures.append("分割线应至少重复一次")
	if rule.text.count("╍") != rule.text.length():
		failures.append("分割线应该全是 ╍")

	rule.setup("■")
	if rule.text.length() <= 0:
		failures.append("换符号后分割线应至少重复一次")
	if rule.text.count("■") != rule.text.length():
		failures.append("换符号后分割线应该全是 ■")

	if failures.is_empty():
		print("CHECK OK")
		get_tree().quit(0)
	else:
		print("CHECK FAIL")
		for failure in failures:
			print("  - ", failure)
		get_tree().quit(1)
