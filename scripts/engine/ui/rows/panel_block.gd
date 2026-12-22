extends Control
## 一块按绝对坐标摆放面板的画布。
## 
## 属于 EraFlet 的 UI 行部件。
## 
## 面板用绝对坐标摆放，画布高度按孩子占到的最大范围自量，[br]
## 所以面板内容变多时后面的文字行会被推下去。[br]
## 不再裁剪内容，也不再推溢出警告。
## 
## 面板里的按钮和选择项由按钮协议提供，容器级别的查询沿子树递归问。

## 面板里的按钮被点击，[param id] 是按钮编号。
signal picked(id: int)

## 面板里的选择项被点击。内容可以接这个信号处理互斥、上限等业务规则。
signal toggled(id: int, selected: bool)

const ButtonScan := preload("res://scripts/engine/ui/era_button_scan.gd")


func _ready() -> void:
	ButtonScan.forward_signals(self, self)
	if not child_entered_tree.is_connected(_watch_child):
		child_entered_tree.connect(_watch_child)
	for child in get_children():
		_watch_child(child)


## 已经建好的动作按钮编号，按升序排列。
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


## 用来核对某个编号这一轮参不参与 [method Era.input]。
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


## 所有被选中的选择项编号，按升序排列。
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


## 灰显或恢复，禁用期间点击无效。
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


## 输入结束后由引擎调用，整块按钮失效。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## block.make_inert()
## [/codeblock]
func make_inert() -> void:
	ButtonScan.make_inert(self)


## 画布高度按孩子占到的最大范围算。
func _get_minimum_size() -> Vector2:
	var extent := Vector2.ZERO
	for child in get_children():
		if child is Control:
			var control: Control = child
			extent = extent.max(control.position + control.size)
	return extent


func _watch_child(node: Node) -> void:
	if node is Control and not node.resized.is_connected(_on_child_resized):
		node.resized.connect(_on_child_resized)


func _on_child_resized() -> void:
	update_minimum_size()
