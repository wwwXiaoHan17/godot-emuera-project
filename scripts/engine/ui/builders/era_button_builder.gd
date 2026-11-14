extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraButtonBuilder，动作按钮 builder（[code]Era.btn[/code] 的产物）。
##
## 数据字典：[code]{kind:"button", id:int, text:String, align:int, hide_number:bool}[/code]，
## 与 [code]Era.print_button[/code] 容器里现产的一致。

var _text: String
var _id: int
var _align: int
var _hide_number: bool


func _init(text: String, id: int, align: int, hide_number: bool) -> void:
	_text = text
	_id = id
	_align = align
	_hide_number = hide_number


func to_item() -> Dictionary:
	return {
		"kind": "button",
		"id": _id,
		"text": _text,
		"align": _align,
		"hide_number": _hide_number,
	}
