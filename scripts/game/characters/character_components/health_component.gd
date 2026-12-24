class_name HealthComponent extends CharacterComponent
## 生命组件。
##
## 数值夹在 0 与 [member max_value] 之间，变化后发出 [signal CharacterComponent.field_changed]。

@export var value: int = 100
@export var max_value: int = 100


func _init() -> void:
	display_name = "生命"


func get_component_type() -> Script:
	return HealthComponent


## 扣血，结果不小于 0。
##
## [param amount]： 扣血量。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## health.hurt(10)
## [/codeblock]
func hurt(amount: int) -> void:
	var next_value := clampi(value - amount, 0, max_value)
	if value == next_value:
		return
	value = next_value
	_notify(&"value")


## 回血，结果不超过 [member max_value]。
##
## [param amount]： 回血量。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## health.heal(10)
## [/codeblock]
func heal(amount: int) -> void:
	hurt(-amount)
