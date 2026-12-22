class_name EraButtonScan
extends RefCounted
## 按钮协议的工具函数。
## 
## 沿一棵节点子树递归查找实现了按钮协议的部件。[br]
## 动作按钮用 [code]era_button_id()[/code] 标识，选择项用 [code]era_toggle_id()[/code] 标识。[br]
## 容器和引擎都用这里的函数，不再各自维护“编号到节点”的登记表。


## 收集子树里所有动作按钮，先序。
## 
## [param root]： 子树的根，通常是某个 builder 的产物。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var buttons: Array[Node] = EraButtonScan.collect_buttons(Era.show(Era.btn("确定", 1)))
## [/codeblock]
static func collect_buttons(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	_collect(root, result, "era_button_id")
	return result


## 收集子树里所有选择项，先序。
## 
## [param root]： 子树的根。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var toggles: Array[Node] = EraButtonScan.collect_toggles(grid)
## [/codeblock]
static func collect_toggles(root: Node) -> Array[Node]:
	var result: Array[Node] = []
	_collect(root, result, "era_toggle_id")
	return result


## 子树里所有动作按钮的编号，升序。
## 
## [param root]： 子树的根。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var ids: Array[int] = EraButtonScan.button_ids(grid)
## [/codeblock]
static func button_ids(root: Node) -> Array[int]:
	var ids: Array[int] = []
	for button in collect_buttons(root):
		ids.append(int(button.era_button_id()))
	ids.sort()
	return ids


## 按编号找一个动作按钮。
## 
## [param root]： 子树的根。
## 
## [param id]： 按钮编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var button: Node = EraButtonScan.find_button(grid, 1)
## [/codeblock]
## 
## [color=red][i]✗Error: 找不到时返回 [code]null[/code]。[/i][/color]
static func find_button(root: Node, id: int) -> Node:
	for button in collect_buttons(root):
		if int(button.era_button_id()) == id:
			return button
	return null


## 按编号找一个选择项。
## 
## [param root]： 子树的根。
## 
## [param id]： 选择项编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var toggle: Node = EraButtonScan.find_toggle(grid, 2)
## [/codeblock]
## 
## [color=red][i]✗Error: 找不到时返回 [code]null[/code]。[/i][/color]
static func find_toggle(root: Node, id: int) -> Node:
	for toggle in collect_toggles(root):
		if int(toggle.era_toggle_id()) == id:
			return toggle
	return null


## 子树里所有被选中的选择项编号，升序。
## 
## [param root]： 子树的根。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var ids: Array[int] = EraButtonScan.selected_ids(grid)
## [/codeblock]
static func selected_ids(root: Node) -> Array[int]:
	var ids: Array[int] = []
	for toggle in collect_toggles(root):
		if bool(toggle.is_selected()):
			ids.append(int(toggle.era_toggle_id()))
	ids.sort()
	return ids


## 灰显或恢复某个编号，编号可能是动作按钮或选择项。
## 
## [param root]： 子树的根。
## 
## [param id]： 按钮或选择项编号。
## 
## [param disabled]： 为 [code]true[/code] 时灰显。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraButtonScan.set_disabled(grid, 1, true)
## [/codeblock]
static func set_disabled(root: Node, id: int, disabled: bool) -> void:
	var node: Node = find_button(root, id)
	if node == null:
		node = find_toggle(root, id)
	if node != null and node.has_method("era_set_disabled"):
		node.era_set_disabled(disabled)


## 让子树里所有按钮和选择项失效。
## 
## [param root]： 子树的根。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraButtonScan.make_inert(grid)
## [/codeblock]
static func make_inert(root: Node) -> void:
	for button in collect_buttons(root):
		if button.has_method("make_inert"):
			button.make_inert()
	for toggle in collect_toggles(root):
		if toggle.has_method("make_inert"):
			toggle.make_inert()


## 把子树里按钮的 [signal] 信号转给容器的同名信号。
## 
## [param root]： 子树的根。
## 
## [param owner]： 要转发的容器，需要 [code]picked[/code] 与 [code]toggled[/code] 两个信号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## EraButtonScan.forward_signals(self, self)
## [/codeblock]
static func forward_signals(root: Node, owner: Object) -> void:
	for button in collect_buttons(root):
		if not button.has_signal("picked"):
			continue
		button.picked.connect(func(id: int) -> void: owner.picked.emit(id))
	for toggle in collect_toggles(root):
		if not toggle.has_signal("era_toggled"):
			continue
		toggle.era_toggled.connect(func(id: int, selected: bool) -> void: owner.toggled.emit(id, selected))


static func _collect(node: Node, out: Array[Node], method: String) -> void:
	if node == null:
		return
	if node.has_method(method):
		out.append(node)
	for child in node.get_children():
		_collect(child, out, method)
