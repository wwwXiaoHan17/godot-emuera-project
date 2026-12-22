class_name EraVBoxBuilder extends AbstractEraNodeBuilder
## 竖排容器 builder。
## 
## 由 [code]Era.vbox[/code] 产出，产物是一个 [VBoxContainer]。[br]
## 孩子从上到下排，可以装任何 builder 产物。

var _separation := 0


func _init(separation: int = 0) -> void:
	_separation = separation


## 造一个竖排容器。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.vbox(4).child(Era.text("第一行")).child(Era.text("第二行")))
## [/codeblock]
func build():
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", _separation)
	_mark_consumed()
	_build_child_nodes(box)
	return apply_properties(box)


## 孩子之间的间距，单位像素。
## 
## [param value]： 间距。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.vbox().separation(8)
## [/codeblock]
func separation(value: int):
	property_setters.append(func(v: Control): v.add_theme_constant_override("separation", value))
	return self
