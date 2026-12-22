class_name EraButtonBuilder extends AbstractEraNodeBuilder
## 动作按钮 builder。
## 
## 由 [code]Era.btn[/code] 产出，产物是按钮行部件。

const BUTTON_ROW_SCENE := preload("res://scripts/engine/ui/rows/button_row.tscn")

var _text: String
var _id: int
var _align: int
var _hide_number: bool


func _init(text: String, id: int, align: int, hide_number: bool) -> void:
	_text = text
	_id = id
	_align = align
	_hide_number = hide_number


## 造一个按钮。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.btn("确定", 1))
## [/codeblock]
func build():
	var row: Variant = BUTTON_ROW_SCENE.instantiate()
	row.setup(_text, _id, _align, _hide_number)
	_mark_consumed()
	return apply_properties(row)


## 横向撑满父容器给的宽度。
## 
## 默认不开启，按钮宽度跟文字长度走。[br]
## 需要按钮占满整行或整格时显式调用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.vbox(4).child(Era.btn("确定", 1).expand()))
## [/codeblock]
func expand():
	_expand_set = true
	property_setters.append(func(v: Control): v.size_flags_horizontal = Control.SIZE_EXPAND_FILL)
	return self


## 横向不抢宽度，宽度跟文字长度走。这是默认行为。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.grid(2).child(Era.btn("确定", 1).no_expand()))
## [/codeblock]
func no_expand():
	_expand_set = true
	property_setters.append(func(v: Control): v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN)
	return self
