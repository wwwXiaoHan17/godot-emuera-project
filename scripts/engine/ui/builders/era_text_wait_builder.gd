class_name EraTextWaitBuilder extends AbstractEraNodeBuilder
## 等待文字行 builder。
## 
## 由 [code]Era.text_wait[/code] 产出，产物与 [code]EraTextBuilder[/code] 相同。[br]
## 等键由 [method Era.screen] 承接，[method build] 里不等待。

const TEXT_ROW_SCENE := preload("res://scripts/engine/ui/rows/text_row.tscn")

var _text: String
var _color: Color
var _align: int


func _init(text: String, color: Color, align: int) -> void:
	_text = text
	_color = color
	_align = align


## 造一行文字。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await Era.screen(Era.text_wait("按任意键继续"))
## [/codeblock]
## 
## [color=yellow][i]⚠︎Warning： 只能用 [method Era.screen] 提交，[method Era.show] 不等键。[/i][/color]
func build():
	var row: Variant = TEXT_ROW_SCENE.instantiate()
	row.setup(_text, _color, _align)
	_mark_consumed()
	return apply_properties(row)
