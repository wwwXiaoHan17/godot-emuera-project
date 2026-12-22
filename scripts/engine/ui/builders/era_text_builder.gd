class_name EraTextBuilder extends AbstractEraNodeBuilder
## 文字行 builder。
## 
## 由 [code]Era.text[/code] 产出，产物是文字行部件。

const TEXT_ROW_SCENE := preload("res://scripts/engine/ui/rows/text_row.tscn")

# private 
var _text: String
var _color: Color
var _align: int

# public 
var text: String:
	set(value):
		_text = value
		text = _text
	get:
		return _text
var color: Color:
	set(value):
		_color = value
		color = _color
	get:
		return _color
var align: int:
	get:
		return _align

func _init(text: String, color: Color, align: int) -> void:
	_text = text
	_color = color
	_align = align


## 造一行文字。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.text("你好"))
## [/codeblock]
func build():
	var row: Variant = TEXT_ROW_SCENE.instantiate()
	row.setup(_text, _color, _align)
	_mark_consumed()
	return apply_properties(row)
