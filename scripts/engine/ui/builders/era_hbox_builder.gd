extends "res://scripts/engine/ui/builders/era_node_builder.gd"
## EraHBoxBuilder，横排段 builder（[code]Era.hbox[/code] 的产物；只能作为面板 / 页签的孩子）。
##
## 数据字典：[code]{kind:"hbox", separation:int, items:Array}[/code]，items = 孩子的
## [method to_item] 按序；gap 展开成空格文字行（与 [code]print_gap[/code] 在容器里的
## 落法一致）；格子 / 面板块 / 页签不能进横排段（与 begin_grid / begin_panels /
## begin_tabs 的警告一致），警告后跳过。

const PALETTE := preload("res://scripts/engine/ui/era_palette.tres")

var _separation := 0


func _init(separation: int = 0) -> void:
	_separation = separation


func to_item() -> Dictionary:
	var items: Array = []
	for child in child_builders:
		var c: Variant = child
		var d: Dictionary = c.to_item()
		match str(d.get("kind", "")):
			"gap":
				for i in int(d.get("count", 1)):
					items.append({
						"kind": "text",
						"text": " ",
						"color": PALETTE.normal,
						"align": HORIZONTAL_ALIGNMENT_LEFT,
					})
			"grid":
				push_warning("Era：横排段里不能开格子")
			"panels":
				push_warning("Era：横排段里不能开面板块")
			"tabs":
				push_warning("Era：页签只能由 Era.tabs 在顶层提交")
			_:
				items.append(d)
	return {"kind": "hbox", "separation": _separation, "items": items}
