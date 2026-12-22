class_name EraCellBuilder extends AbstractEraNodeBuilder
## 纯文字格 builder。
## 
## 由 [code]Era.cell[/code] 产出，产物是一个 [Label]。[br]
## 不可点、不带编号，用于表头、状态面板和一行里的文字。

var _text: String
var _color: Color
var _align: int


func _init(text: String, color: Color, align: int) -> void:
	_text = text
	_color = color
	_align = align


## 造一个文字格。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.grid(2).child(Era.cell("姓名")))
## [/codeblock]
func build():
	var label := Label.new()
	label.text = _text
	label.horizontal_alignment = _align as HorizontalAlignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_color_override("font_color", _color)
	_mark_consumed()
	return apply_properties(label)


## 自动换行方式，直接用 Godot 的 [enum TextServer.AutowrapMode]。
## 
## [param mode]： 例如 [code]TextServer.AUTOWRAP_WORD_SMART[/code]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.cell("很长的一段话").max_size(390, -1).autowrap(TextServer.AUTOWRAP_WORD_SMART)
## [/codeblock]
func autowrap(mode: int):
	property_setters.append(func(v: Control): v.autowrap_mode = mode)
	return self
