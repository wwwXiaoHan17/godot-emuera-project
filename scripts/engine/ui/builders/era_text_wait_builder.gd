extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraTextWaitBuilder，等待文字行 builder（[code]Era.text_wait[/code] 的产物）。
##
## 字段与 [code]EraTextBuilder[/code] 相同，但 [code]kind[/code] 为 [code]text_wait[/code]：
## 提交时先上屏这一行、再等任意键（等键由 [method Era.screen] 承接，调用写 [code]await[/code]）。
## 只能放 [code]Era.screen[/code] 数组；[code]Era.show[/code] 与容器会警告忽略。

var _text: String
var _color: Color
var _align: int


func _init(text: String, color: Color, align: int) -> void:
	_text = text
	_color = color
	_align = align


func to_item() -> Dictionary:
	return {"kind": "text_wait", "text": _text, "color": _color, "align": _align}
