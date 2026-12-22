class_name EraGapBuilder extends AbstractEraNodeBuilder
## 空行 builder。
## 
## 由 [code]Era.gap[/code] 产出，产物是若干个空文字行。[br]
## 用空格占高度，跟 Emuera 的空行一致。

const PALETTE := preload("res://scripts/engine/ui/era_palette.tres")
const TEXT_ROW_SCENE := preload("res://scripts/engine/ui/rows/text_row.tscn")

var _count: int


func _init(count: int) -> void:
	_count = maxi(0, count)


## 造若干个空行。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.gap(2))
## [/codeblock]
func build():
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	for index in _count:
		var row: Variant = TEXT_ROW_SCENE.instantiate()
		row.setup(" ", PALETTE.normal, HORIZONTAL_ALIGNMENT_LEFT)
		box.add_child(row)
	_mark_consumed()
	return apply_properties(box)
