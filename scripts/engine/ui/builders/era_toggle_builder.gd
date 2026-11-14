extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraToggleBuilder，选择项 builder（[code]Era.toggle[/code] 的产物）。
##
## 数据字典：[code]{kind:"toggle", id:int, text:String, selected:bool, disabled:bool}[/code]，
## 与 [code]Era.print_toggle[/code] 容器里现产的一致。

var _text: String
var _id: int
var _selected: bool
var _disabled: bool


func _init(text: String, id: int, selected: bool, disabled: bool) -> void:
	_text = text
	_id = id
	_selected = selected
	_disabled = disabled


func to_item() -> Dictionary:
	return {
		"kind": "toggle",
		"id": _id,
		"text": _text,
		"selected": _selected,
		"disabled": _disabled,
	}
