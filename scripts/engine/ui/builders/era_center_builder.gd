class_name EraCenterBuilder extends AbstractEraNodeBuilder
## 居中容器 builder。
## 
## 由 [code]Era.center[/code] 产出，产物是一个 [CenterContainer]。[br]
## 孩子按自身最小尺寸居中摆放，容器本身撑满父容器给的空间。


## 造一个居中容器。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.center().child(Era.image(preload("res://assets/hoshino.png")).max_size(64, 64)))
## [/codeblock]
func build():
	var box := CenterContainer.new()
	_mark_consumed()
	_build_child_nodes(box)
	return apply_properties(box)
