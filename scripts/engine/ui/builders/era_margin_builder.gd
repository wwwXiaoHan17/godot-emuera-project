class_name EraMarginBuilder extends AbstractEraNodeBuilder
## 外边距容器 builder。
## 
## 由 [code]Era.margin[/code] 产出，产物是一个 [MarginContainer]。[br]
## 四边留白用 [method margin] 一次设完，或用单边方法逐个设。

var _left := 0
var _top := 0
var _right := 0
var _bottom := 0


func _init(left: int, top: int, right: int, bottom: int) -> void:
	_left = left
	_top = top
	_right = right
	_bottom = bottom


## 造一个带留白的容器。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.margin(5, 5, 5, 5).child(Era.cell("内容")))
## [/codeblock]
func build():
	var box := MarginContainer.new()
	_apply_margins(box)
	_mark_consumed()
	_build_child_nodes(box)
	return apply_properties(box)


## 一次设置四边留白。
## 
## [param left]： 左边留白。
## 
## [param top]： 上边留白。
## 
## [param right]： 右边留白。
## 
## [param bottom]： 下边留白。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.margin(0, 0, 0, 0).margin(8, 8, 8, 8)
## [/codeblock]
func margin(left: int, top: int, right: int, bottom: int):
	property_setters.append(func(v: Control):
		v.add_theme_constant_override("margin_left", left)
		v.add_theme_constant_override("margin_top", top)
		v.add_theme_constant_override("margin_right", right)
		v.add_theme_constant_override("margin_bottom", bottom)
	)
	return self


## 只设左边留白。
## 
## [param value]： 留白像素。
func margin_left(value: int):
	property_setters.append(func(v: Control): v.add_theme_constant_override("margin_left", value))
	return self


## 只设上边留白。
## 
## [param value]： 留白像素。
func margin_top(value: int):
	property_setters.append(func(v: Control): v.add_theme_constant_override("margin_top", value))
	return self


## 只设右边留白。
## 
## [param value]： 留白像素。
func margin_right(value: int):
	property_setters.append(func(v: Control): v.add_theme_constant_override("margin_right", value))
	return self


## 只设下边留白。
## 
## [param value]： 留白像素。
func margin_bottom(value: int):
	property_setters.append(func(v: Control): v.add_theme_constant_override("margin_bottom", value))
	return self


func _apply_margins(box: MarginContainer) -> void:
	box.add_theme_constant_override("margin_left", _left)
	box.add_theme_constant_override("margin_top", _top)
	box.add_theme_constant_override("margin_right", _right)
	box.add_theme_constant_override("margin_bottom", _bottom)
