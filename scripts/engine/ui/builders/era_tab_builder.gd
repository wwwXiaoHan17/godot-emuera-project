class_name EraTabBuilder extends AbstractEraNodeBuilder
## 单个页签 builder。
## 
## 由 [code]Era.tab[/code] 产出，只能作为 [code]Era.tabs[/code] 的孩子。[br]
## 产物是一个带内边距的 [MarginContainer]，里面的 [VBoxContainer] 按顺序竖排内容。[br]
## 页签标题由 [method Era.tabs] 取走，写进页签条。

## 页签内容竖排时的行距。
const LINE_GAP := 4.0

var _title: String


func _init(title: String) -> void:
	_title = title


## 这个页签的标题。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.tab("页签一").tab_title()
## [/codeblock]
func tab_title() -> String:
	return _title


## 造一个页签页面。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.tabs().child(Era.tab("页签一").child(Era.text("内容"))))
## [/codeblock]
func build():
	var page := MarginContainer.new()
	var box := VBoxContainer.new()
	box.name = "Content"
	box.add_theme_constant_override("separation", int(LINE_GAP))
	page.add_child(box)
	_mark_consumed()
	_build_child_nodes(box)
	return apply_properties(page)
