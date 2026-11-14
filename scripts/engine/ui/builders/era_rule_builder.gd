extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraRuleBuilder，分割线 builder（[code]Era.rule[/code] 的产物）。
##
## 数据字典：[code]{kind:"rule", char:String}[/code]，与 [code]Era.print_rule[/code]
## 容器里现产的一致。

var _char: String


func _init(char: String) -> void:
	_char = char


func to_item() -> Dictionary:
	return {"kind": "rule", "char": _char}
