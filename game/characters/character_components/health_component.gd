class_name HealthComponent extends EraCharacterComponent
## 生命组件。
##
## 数值夹在 0 到 [member max_value]；扣血回血用 [method hurt] / [method heal]，[br]
## 数值实际变化后走组件事件链，即 [code]field_changed[/code] 与 [code]component_changed[/code]。

## 当前生命。
@export var value: int = 100
## 生命上限，扣血回血的夹取边界。
@export var max_value: int = 100


func _init() -> void:
	display_name = "生命"


## 组件类型身份。子类与本体使用同一身份，互相替换，不并存。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var identity := HealthComponent.new().component_type()
## [/codeblock]
func component_type() -> Script:
	return HealthComponent


## 扣血。
##
## [param amount]： 要扣掉的生命值。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var health := HealthComponent.new()
## health.hurt(10)
## [/codeblock]
##
## 结果夹在 0 到 [member max_value]，数值没变就不发事件。
func hurt(amount: int) -> void:
	var old_value := value
	value = clampi(value - amount, 0, max_value)
	if value != old_value:
		_emit_changed(&"value", old_value, value)
		_mark_changed(&"value")


## 回血。
##
## [param amount]： 要恢复的生命值。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var health := HealthComponent.new()
## health.heal(10)
## [/codeblock]
##
## 等于反向扣血，结果同样夹在 0 到 [member max_value]。
func heal(amount: int) -> void:
	hurt(-amount)
