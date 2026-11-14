extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraCellBuilder，纯文字格 builder（[code]Era.cell[/code] 的产物）。
##
## 数据字典：[code]{kind:"cell", text:String, color:Color, align:int}[/code]，
## 与 [code]Era.print_cell[/code] 容器里现产的一致（color 由工厂按 [code]_style_color[/code]
## 同表换算后传入）。

var _text: String
var _color: Color
var _align: int


func _init(text: String, color: Color, align: int) -> void:
	_text = text
	_color = color
	_align = align


func to_item() -> Dictionary:
	return {"kind": "cell", "text": _text, "color": _color, "align": _align}
