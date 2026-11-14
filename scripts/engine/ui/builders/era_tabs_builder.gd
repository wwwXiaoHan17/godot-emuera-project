extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraTabsBuilder，页签块 builder（[code]Era.tabs[/code] 的产物；只能顶层提交）。
##
## 数据字典：[code]{kind:"tabs", rows:int, tabs:Array}[/code]，tabs = 各 [code]Era.tab[/code]
## 的 [method to_item] 按序（数据视图）；提交时 Era 组装成现管线要的
## [code]{title, items}[/code] 数组交给 [code]_commit_tabs[/code]。

var rows := 0


func _init(row_count: int) -> void:
	if row_count <= 0:
		push_warning("Era：Era.tabs 的 rows 应该大于 0，已按 1 行处理")
	rows = maxi(1, row_count)


func to_item() -> Dictionary:
	var tabs: Array = []
	for child in child_builders:
		var c: Variant = child
		tabs.append(c.to_item())
	return {"kind": "tabs", "rows": rows, "tabs": tabs}
