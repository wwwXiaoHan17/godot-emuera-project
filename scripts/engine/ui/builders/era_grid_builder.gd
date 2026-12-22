class_name EraGridBuilder extends AbstractEraNodeBuilder
## 多列格子 builder。
## 
## 由 [code]Era.grid[/code] 产出，产物是一个 [GridContainer]。[br]
## 列宽由 [GridContainer] 自己按孩子的实际宽度分配，不再预先切固定列宽。[br]
## 动作按钮默认撑满整格，孩子自己调过 [method EraButtonBuilder.no_expand] 时按孩子说的算。

const GRID_ROW_SCENE := preload("res://scripts/engine/ui/rows/grid_row.tscn")

var _columns := 3


func _init(columns: int = 3) -> void:
	_columns = maxi(1, columns)


## 造一个多列格子。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.grid(2).child(Era.btn("确定", 1)).child(Era.cell("说明")))
## [/codeblock]
func build():
	var grid: Variant = GRID_ROW_SCENE.instantiate()
	grid.setup(_columns)
	_mark_consumed()
	for index in child_builders.size():
		var child_builder: Variant = child_builders[index]
		if child_builder == null:
			continue
		var node: Variant = child_builder.build()
		if node == null:
			continue
		grid.add_child(node)
		if node.has_method("era_button_id") and not bool(child_builder.get("_expand_set")):
			(node as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return apply_properties(grid)
