class_name EraPanelsBuilder extends AbstractEraNodeBuilder
## 面板块 builder。
## 
## 由 [code]Era.panels[/code] 产出，产物是一块 [Control] 画布，孩子是按坐标摆放的面板。[br]
## 画布高度按孩子占到的最大范围自量，所以面板内容变多时后面的文字行会被推下去。

const PANEL_BLOCK_SCENE := preload("res://scripts/engine/ui/rows/panel_block.tscn")


## 造一块面板画布。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.panels().child(Era.panel(0, 0, 200, 60, 2).child(Era.cell("内容"))))
## [/codeblock]
func build():
	var canvas: Variant = PANEL_BLOCK_SCENE.instantiate()
	_mark_consumed()
	_build_child_nodes(canvas)
	return apply_properties(canvas)
