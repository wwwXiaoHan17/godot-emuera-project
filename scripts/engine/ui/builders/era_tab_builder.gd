extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraTabBuilder，单个页签 builder（[code]Era.tab[/code] 的产物；只能作为
## [code]Era.tabs[/code] 的孩子）。
##
## 数据字典：[code]{title:String, items:Array}[/code]（不带 kind，与 begin_tab /
## end_tab 现产一致）；items 数据视图 = 孩子的 [method to_item] 按序，
## 真正提交时 Era 会把格子 / 面板孩子换成节点形态。

var _title: String


func _init(title: String) -> void:
	_title = title


func to_item() -> Dictionary:
	var items: Array = []
	for child in child_builders:
		var c: Variant = child
		items.append(c.to_item())
	return {"title": _title, "items": items}
