class_name EraBoxBuilder extends AbstractEraNodeBuilder
## 面板容器 builder。
## 
## 由 [code]Era.box[/code] 产出，产物是一个自动布局的 [PanelContainer]。[br]
## 和 [code]Era.panel[/code] 的区别是 [code]Era.box[/code] 跟着父容器排，不自己定坐标。


## 造一个面板容器。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.box().child(Era.cell("内容")))
## [/codeblock]
func build():
	var box := PanelContainer.new()
	_mark_consumed()
	_build_child_nodes(box)
	return apply_properties(box)
