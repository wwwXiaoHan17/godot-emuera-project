class_name EraMapBuilder extends AbstractEraNodeBuilder
## eraTW 风格字符画 builder。
## 
## 由 [code]Era.map[/code] 产出，产物是一块彩色字符画。[br]
## 行内的半角数字会变成真按钮，点它们能让 [method Era.input] 返回对应编号。

const ASCII_MAP_ROW_SCENE := preload("res://scripts/engine/ui/rows/ascii_map_row.tscn")

var _rows: Array
var _colors: Array
var _color: Color


func _init(rows: Array, colors: Array, default_color: Color) -> void:
	_rows = rows
	_colors = colors
	_color = default_color


## 造一块字符画。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var map: Variant = Era.show(Era.map(["01 02"], ["", ""]))
## [/codeblock]
func build():
	var row: Variant = ASCII_MAP_ROW_SCENE.instantiate()
	row.setup(_rows, _colors, _color)
	_mark_consumed()
	return apply_properties(row)
