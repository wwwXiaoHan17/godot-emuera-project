extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraMapBuilder，eraTW 风格字符画 builder（[code]Era.map[/code] 的产物）。
##
## 数据字典：[code]{kind:"map", rows:Array, colors:Array, color:Color}[/code]，
## 与 [code]Era.print_map[/code] 容器里现产的一致。

var _rows: Array
var _colors: Array
var _color: Color


func _init(rows: Array, colors: Array, default_color: Color) -> void:
	_rows = rows
	_colors = colors
	_color = default_color


func to_item() -> Dictionary:
	return {"kind": "map", "rows": _rows, "colors": _colors, "color": _color}
