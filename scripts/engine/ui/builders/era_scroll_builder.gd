class_name EraScrollBuilder extends AbstractEraNodeBuilder
## 滚动容器 builder。
## 
## 由 [code]Era.scroll[/code] 产出，产物是一个 [ScrollContainer]。[br]
## 内容超出时出现滚动条，滚动方式用 [method h_scroll] 与 [method v_scroll] 设。


## 造一个滚动容器。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.scroll().child(Era.vbox(4).child(Era.text("很长的一列"))))
## [/codeblock]
func build():
	var scroll := ScrollContainer.new()
	_mark_consumed()
	_build_child_nodes(scroll)
	return apply_properties(scroll)


## 横向滚动方式，直接用 Godot 的 [enum ScrollContainer.ScrollMode]。
## 
## [param mode]： 例如 [code]ScrollContainer.SCROLL_MODE_DISABLED[/code]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.scroll().h_scroll(ScrollContainer.SCROLL_MODE_DISABLED)
## [/codeblock]
func h_scroll(mode: int):
	property_setters.append(func(v: Control): v.horizontal_scroll_mode = mode)
	return self


## 纵向滚动方式，直接用 Godot 的 [enum ScrollContainer.ScrollMode]。
## 
## [param mode]： 例如 [code]ScrollContainer.SCROLL_MODE_AUTO[/code]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.scroll().v_scroll(ScrollContainer.SCROLL_MODE_AUTO)
## [/codeblock]
func v_scroll(mode: int):
	property_setters.append(func(v: Control): v.vertical_scroll_mode = mode)
	return self
