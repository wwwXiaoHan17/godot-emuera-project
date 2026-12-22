class_name FlagTableComponent
extends EraCharacterComponent
## 角色标记表。
##
## 这是可选组件，存放角色侧的整数标记，对标 Emuera 的角色变量口径。[br]
## CSV 导入的 [code]flag[/code] 行、事件里的开关和计数类数据都存在这里。[br]
## 只存整数。值实际变化时发 [signal EraCharacterComponent.component_changed]，[br]
## 此时 [param what] 为 [code]&"values"[/code]。

## 标记表：键为英文标记 id，值为整数。
@export var values: Dictionary[StringName, int] = {}


func _init() -> void:
	display_name = "标记"


## 设置整数标记，值实际变化时才发 [signal EraCharacterComponent.component_changed]，此时携带的字段名为 [code]&"values"[/code]。
##
## [param flag]： 标记键，英文标记 id。
##
## [param value]： 新的整数值。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 标记 := FlagTableComponent.new()
## 标记.set_flag(&"trust", 10)
## [/codeblock]
func set_flag(flag: StringName, value: int) -> void:
	var old := int(values.get(flag, 0))
	if old == value:
		return
	values[flag] = value
	_emit_changed(&"values", old, value)
	_mark_changed(&"values")


## 读取整数标记，没有设置过时返回 [param default]。
##
## [param flag]： 标记键，英文标记 id。
##
## [param default]： 未设置时的回退值，默认 0。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 标记 := FlagTableComponent.new()
## 标记.set_flag(&"trust", 10)
## var 好感 := 标记.get_flag(&"trust")
## var 未设 := 标记.get_flag(&"anger", -1)
## [/codeblock]
func get_flag(flag: StringName, default: int = 0) -> int:
	return int(values.get(flag, default))


## 增减整数标记并返回新值。
##
## [param flag]： 标记键，英文标记 id。
##
## [param delta]： 增减量，负数表示减少。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var 标记 := FlagTableComponent.new()
## 标记.set_flag(&"trust", 10)
## var 新值 := 标记.add_flag(&"trust", 5)
## [/codeblock]
func add_flag(flag: StringName, delta: int) -> int:
	set_flag(flag, get_flag(flag) + delta)
	return get_flag(flag)
