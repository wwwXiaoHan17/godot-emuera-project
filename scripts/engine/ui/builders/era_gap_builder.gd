extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraGapBuilder，空行 builder（[code]Era.gap[/code] 的产物）。
##
## 数据字典：[code]{kind:"gap", count:int}[/code]；提交时等价 [code]Era.print_gap(count)[/code]
## （容器里展开成 count 个空格文字行）。

var _count: int


func _init(count: int) -> void:
	_count = maxi(0, count)


func to_item() -> Dictionary:
	return {"kind": "gap", "count": _count}
