extends GridContainer
## 常驻的多列选项块。
## 
## 属于 UI 行部件，整块是一个 [GridContainer]。
## 
## 列宽由 [GridContainer] 自己按孩子的实际宽度分配，不再预先切固定列宽。[br]
## 块里放的是按钮行部件和文字格，编号与状态由按钮协议提供。[br]
## 容器级别的编号查询走 [EraButtonScan]，沿子树递归问，不再自己维护登记表。

## 动作按钮被点击，按钮的编号交给引擎处理。
signal picked(id: int)

## 选择项被点击。内容可以接这个信号处理互斥、上限等业务规则。
signal toggled(id: int, selected: bool)

const ButtonScan := preload("res://scripts/engine/ui/era_button_scan.gd")


func _ready() -> void:
	ButtonScan.forward_signals(self, self)


## 设置列数。
## 
## [param columns]： 列数，最小按 1 处理。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## const GRID_ROW_SCENE := preload("res://scripts/engine/ui/rows/grid_row.tscn")
## var grid: Variant = GRID_ROW_SCENE.instantiate()
## grid.setup(2)
## [/codeblock]
func setup(columns: int) -> void:
	self.columns = maxi(1, columns)


## 格子里的动作按钮编号，按升序排列。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var ids: Array[int] = grid.button_ids()
## [/codeblock]
func button_ids() -> Array[int]:
	return ButtonScan.button_ids(self)


## 按编号取按钮节点。
## 
## [param id]： 按钮编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var button: Variant = grid.get_button(1)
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
## var active: bool = grid.is_button_active(1)
## [/codeblock]
func is_button_active(id: int) -> bool:
	var button: Variant = ButtonScan.find_button(self, id)
	return button != null and bool(button.is_button_active(id))


## 当前所有被选中的选择项编号，按升序排列。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var ids: Array[int] = grid.get_selected()
## [/codeblock]
func get_selected() -> Array[int]:
	return ButtonScan.selected_ids(self)


## 某个选择项是不是选中状态。
## 
## [param id]： 选择项编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var on: bool = grid.is_selected(1)
## [/codeblock]
func is_selected(id: int) -> bool:
	var toggle: Variant = ButtonScan.find_toggle(self, id)
	return toggle != null and bool(toggle.is_selected())


## 某个选择项是不是禁用状态。
## 
## [param id]： 选择项编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var off: bool = grid.is_disabled(1)
## [/codeblock]
func is_disabled(id: int) -> bool:
	var toggle: Variant = ButtonScan.find_toggle(self, id)
	return toggle != null and bool(toggle.disabled)


## 代码里直接改选中状态，不会发出 [signal toggled] 信号。
## 
## [param id]： 选择项编号。
## 
## [param selected]： 目标选中状态。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## grid.set_selected(1, true)
## [/codeblock]
func set_selected(id: int, selected: bool) -> void:
	var toggle: Variant = ButtonScan.find_toggle(self, id)
	if toggle != null and toggle.has_method("era_set_selected"):
		toggle.era_set_selected(selected)


## 灰显或恢复，禁用期间点击无效。
## 
## [param id]： 按钮或选择项编号。
## 
## [param disabled]： 为 true 时灰显。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## grid.set_disabled(1, true)
## [/codeblock]
func set_disabled(id: int, disabled: bool) -> void:
	ButtonScan.set_disabled(self, id, disabled)


## 整块失效，进下一屏时由引擎调用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## grid.make_inert()
## [/codeblock]
func make_inert() -> void:
	ButtonScan.make_inert(self)
