extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraGridBuilder，多列格子 builder（[code]Era.grid[/code] 的产物；可顶层提交，
## 也可作为面板 / 页签的孩子）。
##
## 数据字典：[code]{kind:"grid", columns:int, items:Array}[/code]；items 即
## [code]GridRow.setup[/code] 的数组元素（与命令式 API 在格子收集模式里现产的一致）：
## [code]Era.btn[/code] → [code]{id, text, kind:"action", hide_number}[/code]；
## [code]Era.toggle[/code] → [code]{id, text, kind:"toggle", selected, disabled}[/code]；
## [code]Era.cell[/code] → [code]{id:-1, text, kind:"text", color, align}[/code]。
## 格子里不能开格子 / 横排段 / 面板 / 页签（与 begin_grid 的警告一致），警告后跳过。

var _columns := 3


func _init(columns: int = 3) -> void:
	_columns = maxi(1, columns)


func to_item() -> Dictionary:
	var items: Array = []
	for child in child_builders:
		var c: Variant = child
		var d: Dictionary = c.to_item()
		match str(d.get("kind", "")):
			"button":
				items.append({
					"id": int(d.get("id", -1)),
					"text": str(d.get("text", "")),
					"kind": "action",
					"hide_number": bool(d.get("hide_number", false)),
				})
			"toggle":
				items.append({
					"id": int(d.get("id", -1)),
					"text": str(d.get("text", "")),
					"kind": "toggle",
					"selected": bool(d.get("selected", false)),
					"disabled": bool(d.get("disabled", false)),
				})
			"cell":
				items.append({
					"id": -1,
					"text": str(d.get("text", "")),
					"kind": "text",
					"color": d.get("color"),
					"align": int(d.get("align", HORIZONTAL_ALIGNMENT_LEFT)),
				})
			_:
				push_warning("Era：格子里只能放 Era.btn / Era.toggle / Era.cell（%s 已跳过）" % str(d.get("kind", "")))
	return {"kind": "grid", "columns": _columns, "items": items}
