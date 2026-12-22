class_name EraPanelBuilder extends AbstractEraNodeBuilder
## 单个绝对定位面板 builder。
## 
## 由 [code]Era.panel[/code] 产出，产物是一个按坐标摆放的 [PanelContainer]。[br]
## 高度由内容撑出来，不再按声明的行数算。
## 
## [param rows] 参数保留在签名里，已经废弃，不参与任何计算。

## 面板内容竖排时的行距。
const LINE_GAP := 4.0

## 以前按声明行数算整块高度用的常量，高度改成内容自量后不再参与计算。
# const LINE_PITCH := 26.0

var _x: int
var _y: int
var _w: int
## 声明的高度。高度改成内容自量后不参与计算，只保留字段。
var _h: int
## 声明的行数。已经废弃，不参与任何计算。
var _rows: int


func _init(x: int, y: int, width: int, height: int, rows: int) -> void:
	_x = x
	_y = y
	_w = width
	_h = height
	_rows = rows


## 造一个绝对定位面板。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.panels().child(Era.panel(0, 0, 200, 60, 2).child(Era.cell("内容"))))
## [/codeblock]
## 
## [color=#98FB98][i]ⓘNotice：高度由内容撑出来。[param rows] 只留在签名里，不参与计算。[/i][/color]
func build():
	var frame := PanelContainer.new()
	frame.position = Vector2(_x, _y)
	# 以前这里按 width 与 height 一起定死面板大小，高度改成内容自量后只留宽度。
	# frame.custom_minimum_size = Vector2(_w, _h)
	frame.custom_minimum_size = Vector2(_w, 0.0)
	frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new()
	box.name = "Content"
	box.add_theme_constant_override("separation", int(LINE_GAP))
	frame.add_child(box)
	_mark_consumed()
	_build_child_nodes(box)
	return apply_properties(frame)
