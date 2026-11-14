extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraPanelBuilder，单个 EraFlet 面板 builder（[code]Era.panel[/code] 的产物；
## 只能作为 [code]Era.panels[/code] 的孩子）。
##
## 数据字典：[code]{x:int, y:int, w:int, h:int, rows:int, items:Array}[/code]
## （不带 kind，与 begin_panel / end_panel 现产一致）；items 数据视图 = 孩子的
## [method to_item] 按序，真正提交时 Era 会把格子 / 面板孩子换成节点形态。

var _x: int
var _y: int
var _w: int
var _h: int
var _rows: int


func _init(x: int, y: int, width: int, height: int, rows: int) -> void:
	_x = x
	_y = y
	_w = width
	_h = height
	_rows = rows


func to_item() -> Dictionary:
	var items: Array = []
	for child in child_builders:
		var c: Variant = child
		items.append(c.to_item())
	return {"x": _x, "y": _y, "w": _w, "h": _h, "rows": _rows, "items": items}
