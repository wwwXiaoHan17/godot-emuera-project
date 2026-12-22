class_name EraToggleBuilder extends AbstractEraNodeBuilder
## 选择项 builder。
## 
## 由 [code]Era.toggle[/code] 产出，产物是选择项行部件。[br]
## 点击只切换自己，不让 [method Era.input] 返回。

const TOGGLE_ROW_SCENE := preload("res://scripts/engine/ui/rows/toggle_row.tscn")

var _text: String
var _id: int
var _selected: bool
var _disabled: bool


func _init(text: String, id: int, selected: bool, disabled: bool) -> void:
	_text = text
	_id = id
	_selected = selected
	_disabled = disabled


## 造一个选择项。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.grid(2).child(Era.toggle("选项", 1, true)))
## [/codeblock]
func build():
	var row: Variant = TOGGLE_ROW_SCENE.instantiate()
	row.setup(_text, _id, _selected, _disabled)
	_mark_consumed()
	return apply_properties(row)
