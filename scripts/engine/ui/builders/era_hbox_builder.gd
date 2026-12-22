class_name EraHBoxBuilder extends AbstractEraNodeBuilder
## 横排段 builder。
## 
## 由 [code]Era.hbox[/code] 产出，产物是一个 [HBoxContainer]。[br]
## 孩子从左到右排，段自己决定长短，不抢宽度。

var _separation := 0


func _init(separation: int = 0) -> void:
	_separation = separation


## 造一个横排段。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.hbox(8).child(Era.cell("A")).child(Era.cell("B")))
## [/codeblock]
func build():
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", _separation)
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_mark_consumed()
	_build_child_nodes(box)
	return apply_properties(box)


## 段内孩子之间的间距，单位像素。
## 
## [param value]： 间距。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.hbox().separation(8)
## [/codeblock]
func separation(value: int):
	property_setters.append(func(v: Control): v.add_theme_constant_override("separation", value))
	return self
