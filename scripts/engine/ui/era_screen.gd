extends Control
## 引擎里常驻的一份屏幕。
##
## 属于 UI 常驻壳，由引擎持有。
##
## 这一份屏幕是引擎里唯一的，包含背景、滚动区、行容器和页面槽。[br]
## 只负责行级别的操作，包括追加、裁上限、滚动、清屏和按宽度算字数。[br]
## 它不认识游戏状态，也不认识事件。
##
## 页面槽 [code]Slot[/code] 留给挂载式页面，现在先隐藏。

## 行数上限。
##
## 超过这个数值时会移除旧的节点，防止节点一直增加导致游戏内存过大。
const MAX_ROWS := 500


@onready var _scroll: ScrollContainer = %Scroll
@onready var _rows: VBoxContainer = %Rows
@onready var _slot: Control = %Slot
@onready var _float: Control = %Float


var _scroll_queued := false



## 追加一行，超过行数上限时移除最旧的行，然后请求滚到底。
##
## 多行连发时只滚一次。
##
## [param row]： 要追加的行节点，通常是行场景的实例。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## var row: Variant = preload("res://scripts/engine/ui/rows/text_row.tscn").instantiate()
## screen.append_row(row)
## row.setup("你好", Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 超过 [constant MAX_ROWS] 行时会移除最旧的行，历史文字随之消失。[/i][/color]
func append_row(row: Control) -> void:
	_rows.add_child(row)
	while _rows.get_child_count() > MAX_ROWS:
		var oldest := _rows.get_child(0)
		_rows.remove_child(oldest)
		oldest.queue_free()
	_request_scroll()


## 当前行数。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## var count: int = screen.row_count()
## [/codeblock]
func row_count() -> int:
	return _rows.get_child_count()


## 当前滚动位置，给校验场景用。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## var offset: int = screen.scroll_offset()
## [/codeblock]
func scroll_offset() -> int:
	return _scroll.scroll_vertical


## 清空所有行，并回到顶部。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## screen.clear_rows()
## [/codeblock]
func clear_rows() -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_scroll.scroll_vertical = 0
	# 内容变短时滚动条尺寸会赖着不走，强制重算一次
	_scroll.get_combined_minimum_size()
	_scroll.queue_sort()


## 把一个挂载式页面放进页面槽，文字流暂时藏起来。
##
## [param page]： 要显示的页面，根节点是 [code]EraScreenPage[/code] 或继承它的场景。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## var page := EraScreenPage.new()
## screen.show_page(page)
## [/codeblock]
func show_page(page: Control) -> void:
	_slot.add_child(page)
	_slot.show()
	_scroll.hide()


## 把页面拿掉，恢复文字流。历史文字和滚动位置都还在。
##
## [param page]： 之前交给 [method show_page] 的页面。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## var page := EraScreenPage.new()
## screen.show_page(page)
## screen.hide_page(page)
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 页面会被 [code]queue_free[/code] 拿掉，之后不要再引用它。[/i][/color]
func hide_page(page: Control) -> void:
	_slot.remove_child(page)
	page.queue_free()
	_slot.hide()
	_scroll.show()


## 把一个节点放进浮动层。浮动层在文字流之上，文字流不隐藏。
## 
## [param node]： 要放进浮动层的节点。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## screen.show_float(Control.new())
## [/codeblock]
func show_float(node: Control) -> void:
	_float.add_child(node)


## 把一个节点从浮动层拿掉并释放。
## 
## [param node]： 之前交给 [method show_float] 的节点。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## screen.hide_float(node)
## [/codeblock]
## 
## [color=yellow][i]⚠︎Warning： 节点会被 [code]queue_free[/code] 拿掉，之后不要再引用它。[/i][/color]
func hide_float(node: Control) -> void:
	_float.remove_child(node)
	node.queue_free()


## 现在浮动层里有几个节点，给校验场景用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var count: int = screen.float_count()
## [/codeblock]
func float_count() -> int:
	return _float.get_child_count()


## 现在槽里有几个页面，给校验场景用。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## var count: int = screen.page_count()
## [/codeblock]
func page_count() -> int:
	return _slot.get_child_count()


## 滚到底。
##
## 等两帧让容器先排版，再按内容高度算目标位置。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## screen.append_row(Label.new())
## await screen.scroll_to_bottom()
## [/codeblock]
##
## [color=yellow][i]⚠︎Warning： 这是协程，想等滚动完成要在调用点写 [code]await[/code]。[/i][/color]
func scroll_to_bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var target := int(_rows.size.y - _scroll.size.y)
	_scroll.scroll_vertical = maxi(0, target)


## 当前文字区宽度，给分割线字数和引擎启动等待用。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## var width: float = screen.text_width()
## [/codeblock]
func text_width() -> float:
	if _rows.size.x > 0.0:
		return _rows.size.x
	return _scroll.size.x


## 按当前文字区宽度，算某个符号要重复几次才能占满一整行。
##
## 拿不到字体或宽度时退回 144，符号为空时返回 0。
##
## [param char]： 要重复的符号，例如 [code]╍[/code] 或 [code]■[/code]。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var screen: Variant = preload("res://scripts/engine/ui/era_screen.tscn").instantiate()
## add_child(screen)
## var count: int = screen.text_char_count("╍")
## [/codeblock]
func text_char_count(char: String) -> int:
	if char.is_empty():
		return 0
	var font: Font = _rows.get_theme_default_font()
	if font == null:
		return 144
	var font_size: int = _rows.get_theme_default_font_size()
	var char_width := font.get_string_size(char, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var width := text_width()
	if char_width <= 0.0 or width <= 0.0:
		return 144
	return maxi(1, int(floor(width / char_width)))


## 合并连续追加时的滚动请求。一帧内只排一次“滚到底”。
func _request_scroll() -> void:
	if _scroll_queued:
		return
	_scroll_queued = true
	await scroll_to_bottom()
	_scroll_queued = false
