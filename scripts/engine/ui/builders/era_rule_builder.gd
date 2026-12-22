class_name EraRuleBuilder extends AbstractEraNodeBuilder
## 分割线 builder。
## 
## 由 [code]Era.rule[/code] 产出，产物是一行分割线。[br]
## 重复次数由分割线自己按节点宽度算，窗口缩放时跟着变。

const RULE_ROW_SCENE := preload("res://scripts/engine/ui/rows/rule_row.tscn")

var _char: String


func _init(char: String) -> void:
	_char = char


## 造一条分割线。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.rule("■"))
## [/codeblock]
func build():
	var row: Variant = RULE_ROW_SCENE.instantiate()
	row.setup(_char)
	_mark_consumed()
	return apply_properties(row)
