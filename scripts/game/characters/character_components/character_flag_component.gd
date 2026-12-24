class_name CharacterFlagComponent
extends CharacterComponent
## 角色标记组件。
##
## 存放角色侧的整数标记，对应 Emuera 的角色变量 CFLAG。

@export var flags: Dictionary[StringName, int] = {}


func _init() -> void:
	display_name = "标记"


## 设置整数标记，值变化时发出字段变更通知。
##
## [param flag]： 标记键。
##
## [param value]： 新的整数值。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## flag_comp.set_flag(&"trust", 10)
## [/codeblock]
func set_flag(flag: StringName, value: int) -> void:
	if flags.has(flag) and get_flag(flag) == value:
		return
	flags[flag] = value
	_notify(&"flags")


## 读取整数标记，未设置时返回 [param default]。
##
## [param flag]： 标记键。
##
## [param default]： 默认值。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## print(flag_comp.get_flag(&"trust"))
## [/codeblock]
func get_flag(flag: StringName, default: int = 0) -> int:
	return int(flags.get(flag, default))


## 增减整数标记并返回新值。
##
## [param flag]： 标记键。
##
## [param delta]： 增减量。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## flag_comp.add_flag(&"trust", 5)
## [/codeblock]
func add_flag(flag: StringName, delta: int) -> int:
	set_flag(flag, get_flag(flag) + delta)
	return get_flag(flag)
