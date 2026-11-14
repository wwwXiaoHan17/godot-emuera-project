extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraPanelsBuilder，面板块 builder（[code]Era.panels[/code] 的产物；可顶层提交，
## 也可作为页签的孩子）。
##
## 数据字典：[code]{kind:"panels", panels:Array}[/code]，panels = 各 [code]Era.panel[/code]
## 的 [method to_item] 按序；提交进页签时 Era 会换成带节点的
## [code]{kind:"panels", block, panels}[/code] 项（不提前 build）。

func _init() -> void:
	pass


func to_item() -> Dictionary:
	var panels: Array = []
	for child in child_builders:
		var c: Variant = child
		panels.append(c.to_item())
	return {"kind": "panels", "panels": panels}
