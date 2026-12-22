extends TabContainer
## 一块带页签的容器。
## 
## 属于 UI 行部件。
## 
## 每个页签的内容根是一个 [VBoxContainer]，项按顺序竖排流进去。[br]
## 整块高度由页签条加最高的一个页签内容撑出来，不再按声明行数定死，也不裁剪内容。
## 
## 页签标题由 [method add_tab_page] 写进页签条。[br]
## 隐藏页签里的按钮本来就不可见，按数字键选不中，不需要额外的簿记。[br]
## 编号与状态由按钮协议提供，容器级别的查询沿子树递归问。

## 动作按钮被点击，[param id] 交给引擎处理，让 [method Era.input] 返回。
signal picked(id: int)

## 选择项被点击。内容可以接这个信号处理互斥、上限等业务规则。
signal toggled(id: int, selected: bool)

const ButtonScan := preload("res://scripts/engine/ui/era_button_scan.gd")

## 每个页签的标题，按加入顺序排。
var _page_titles: Array[String] = []


func _ready() -> void:
	_apply_titles()
	ButtonScan.forward_signals(self, self)
	if get_tab_count() > 0:
		current_tab = 0


## 加一个页签页面。
## 
## [param page]： 页签内容的根节点。
## 
## [param title]： 页签条上显示的标题。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var block: Variant = Era.show(Era.tabs().child(Era.tab("页签一").child(Era.text("内容"))))
## [/codeblock]
func add_tab_page(page: Control, title: String) -> void:
	add_child(page)
	_page_titles.append(title)
	_apply_titles()


## 页签数量，是 [TabContainer] 自带方法的别名，读起来更顺。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var count: int = block.tab_count()
## [/codeblock]
func tab_count() -> int:
	return get_tab_count()


## 所有动作按钮编号，按升序排列，含隐藏页签里的按钮。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var ids: Array[int] = block.button_ids()
## [/codeblock]
func button_ids() -> Array[int]:
	return ButtonScan.button_ids(self)


## 按编号取按钮节点。
## 
## [param id]： 按钮编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var node: Variant = block.get_button(1)
## [/codeblock]
## 
## [color=red][i]✗Error: 编号不存在时返回 [code]null[/code]。[/i][/color]
func get_button(id: int) -> Variant:
	return ButtonScan.find_button(self, id)


## 按编号取选择项节点。
## 
## [param id]： 选择项编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var toggle: Variant = toggle_owner.get_toggle(2)
## [/codeblock]
## 
## [color=red][i]✗Error: 编号不存在时返回 [code]null[/code]。[/i][/color]
func get_toggle(id: int) -> Variant:
	return ButtonScan.find_toggle(self, id)


## 这个按钮这一轮参不参与 [method Era.input]。隐藏页签里的按钮不算。
## 
## [param id]： 按钮编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var active: bool = block.is_button_active(1)
## [/codeblock]
func is_button_active(id: int) -> bool:
	var button: Variant = ButtonScan.find_button(self, id)
	return button != null and bool(button.is_button_active(id))


## 当前所有被选中的选择项编号，按升序排列。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var ids: Array[int] = block.get_selected()
## [/codeblock]
func get_selected() -> Array[int]:
	return ButtonScan.selected_ids(self)


## 某个选择项是不是选中状态。
## 
## [param id]： 选择项编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var on: bool = block.is_selected(1)
## [/codeblock]
func is_selected(id: int) -> bool:
	var toggle: Variant = ButtonScan.find_toggle(self, id)
	return toggle != null and bool(toggle.is_selected())


## 灰显或恢复，禁用期间点击无效。隐藏页签里的按钮一样能灰显。
## 
## [param id]： 按钮或选择项编号。
## 
## [param disabled]： 为 true 时灰显。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## block.set_disabled(1, true)
## [/codeblock]
func set_disabled(id: int, disabled: bool) -> void:
	ButtonScan.set_disabled(self, id, disabled)


## 整块失效，进下一屏时由引擎调用。所有页签里的按钮都变灰。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## block.make_inert()
## [/codeblock]
func make_inert() -> void:
	ButtonScan.make_inert(self)


func _apply_titles() -> void:
	for index in mini(_page_titles.size(), get_tab_count()):
		set_tab_title(index, _page_titles[index])
