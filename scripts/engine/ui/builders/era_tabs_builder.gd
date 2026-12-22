class_name EraTabsBuilder extends AbstractEraNodeBuilder
## 页签块 builder。
## 
## 由 [code]Era.tabs[/code] 产出，产物是一个 [TabContainer]。[br]
## 整块高度由页签条加最高的一个页签内容撑出来，不再按声明行数定死。
## 
## [param rows] 参数保留在签名里，已经废弃，不参与任何计算。

## 以前按声明行数算整块高度用的常量，高度改成内容自量后不再参与计算。
# const LINE_PITCH := 26.0
# const TAB_BAR_FALLBACK := 24.0

const TAB_BLOCK_SCENE := preload("res://scripts/engine/ui/rows/tab_block.tscn")

## 整块占的文字行数。已经废弃，不参与任何计算。
var rows := 0


func _init(row_count: int = 0) -> void:
	rows = maxi(0, row_count)


## 造一个页签块。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.tabs().child(Era.tab("页签一").child(Era.text("内容"))))
## [/codeblock]
## 
## [color=#98FB98][i]ⓘNotice：高度由内容撑出来。[param rows] 只留在签名里，不参与计算。[/i][/color]
func build():
	var block: Variant = TAB_BLOCK_SCENE.instantiate()
	_mark_consumed()
	for index in child_builders.size():
		var tab_builder: Variant = child_builders[index]
		if tab_builder == null:
			continue
		if not tab_builder.has_method("tab_title"):
			push_warning("Era：Era.tabs 的孩子只能是 Era.tab，已跳过 %s" % str(tab_builder))
			continue
		var page: Variant = tab_builder.build()
		if page == null:
			continue
		page.name = "Tab%d" % index
		block.add_tab_page(page, str(tab_builder.tab_title()))
	# 以前这里按页签条、面板留白和行数算死整块高度，并打开裁剪。
	# custom_minimum_size.y = _tab_bar_height() + _panel_padding() + _rows * LINE_PITCH
	# clip_contents = true
	return apply_properties(block)
