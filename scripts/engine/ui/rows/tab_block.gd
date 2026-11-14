extends TabContainer
## TabBlock，页签块
##
## 一块“带页签的死框”：每个页签的内容根是一个 [VBoxContainer]，项按顺序竖排流进去。
## [br][br]
## 整块高度 = 页签条（含面板留白）+ 行数 × 26px（跟 [PanelBlock] 共用同一套行高常量）；
## 内容放不下时会被裁掉，并在那个页签显示出来时 push_warning 报出页签名字。
## [br][br]
## [b]为什么页签的内容根外面还套了一层 [Control][/b]：TabContainer 自己的最小高度
## 是“页签条 + 所有子节点的最小高度”，直接把 VBox 当子节点，内容一多就会把死框顶高。
## 所以每个页签是一个不开自动撑大的 [Control]（负责裁剪 + 把 VBox 铺满内容区），
## VBox 放在它里面。这样 [member Control.custom_minimum_size] 才是真正的高度。
## [br][br]
## 项的类型（由 [code]Era.tabs[/code] 的提交路径收集好后交给 [method build]）：
## [code]text[/code] 文字、[code]cell[/code] 纯文字格、[code]button[/code] 动作按钮、
## [code]toggle[/code] 可切换按钮、[code]rule[/code] 分割线、[code]map[/code] 字符画、
## [code]hbox[/code] 横排段、[code]grid[/code] 预建好的 GridRow、[code]panels[/code] 预建好的 PanelBlock。
## [br][br]
## 数字键选按钮时要先问 [method is_button_active]：只有当前显示页签里的按钮才参与这一轮
## [method Era.input]，隐藏页签的按钮按数字键选不中（鼠标本来也点不到）。
## [br][br]
## 句柄 API：[code]get_current_tab / set_current_tab / set_tab_title / get_tab_count[/code]
## 直接用 [TabContainer] 自带的同名方法；本部件补上内容侧的
## [method tab_count] / [method get_selected] / [method set_disabled] /
## [method is_button_active] / [method button_ids] / [method make_inert]，
## 以及 [signal toggled] / [signal picked] 两个信号。

## 动作按钮被点击，[param id] 交给引擎处理（让 [method Era.input] 返回）。
signal picked(id: int)

## 选择项被点击；内容可以接这个信号处理互斥、上限等业务规则。
signal toggled(id: int, selected: bool)

const FontGuard := preload("res://scripts/engine/ui/font_guard.gd")
const TEXT_ROW_SCENE := preload("res://scripts/engine/ui/rows/text_row.tscn")
const BUTTON_ROW_SCENE := preload("res://scripts/engine/ui/rows/button_row.tscn")
const RULE_ROW_SCENE := preload("res://scripts/engine/ui/rows/rule_row.tscn")
const ASCII_MAP_ROW_SCENE := preload("res://scripts/engine/ui/rows/ascii_map_row.tscn")

## 一行文字的行距（22px 行高 + 4px 间距）；跟 [PanelBlock] 是同一套常量。
const LINE_PITCH := 26.0
## 竖排项之间的间距。
const LINE_GAP := 4.0
## 拿不到页签条高度时的退路（主题默认 24px）。
const TAB_BAR_FALLBACK := 24.0
## 算分割线字数时，给面板留白预留的余量。
const RULE_PADDING := 16.0
## 没传颜色时的默认文字颜色（跟 [AsciiMapRow] 一致）。
const DEFAULT_COLOR := Color(0.78, 0.78, 0.78)

var _palette: EraPalette
var _buttons: Dictionary = {}     # id -> 按钮节点（Button / ButtonRow / 嵌套的 GridRow 或 PanelBlock）
var _button_tab: Dictionary = {}  # id -> 按钮所在页签序号
var _states: Dictionary = {}      # id -> {kind, text, selected, disabled}
var _titles: Array[String] = []
var _rows := 0
var _content_width := 0.0
var _warned_tabs: Dictionary = {}   # 已经报过“内容超出死框”的页签序号


## 构建整块页签。
## [br][br]
## [param tabs] 每项 [code]{title: String, items: [...]}[/code]；
## [param rows] 这块占的文字行数（死框高度用）；
## [param available_width] 当前文字区宽度（算分割线字数、格子列宽用）。
func build(tabs: Array, rows: int, available_width: float) -> void:
	_palette = load("res://scripts/engine/ui/era_palette.tres") as EraPalette
	_rows = maxi(0, rows)
	_content_width = maxf(available_width, 0.0)

	var index := 0
	for tab in tabs:
		if not (tab is Dictionary):
			continue
		var title := str(tab.get("title", ""))
		# 页签内容放在一个“不撑大自己”的 Control 里：
		# 页签是死框，内层 VBox 再高也不能把 TabContainer 的最小高度顶上去。
		var page := Control.new()
		page.name = "Tab%d" % index
		page.clip_contents = true
		page.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(page)
		var box := VBoxContainer.new()
		box.name = "Content"
		box.add_theme_constant_override("separation", int(LINE_GAP))
		page.add_child(box)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# 页签标题：TabContainer 默认用子节点名字，这里改成内容脚本给的中文标题
		set_tab_title(index, title)
		_titles.append(title)
		_build_items(box, tab.get("items", []), index)
		index += 1

	# 死框：页签条 + 面板上下留白 + 行数 × 行距
	custom_minimum_size.y = _tab_bar_height() + _panel_padding() + _rows * LINE_PITCH
	clip_contents = true
	if get_tab_count() > 0:
		current_tab = 0
	tab_changed.connect(_on_tab_changed)
	_check_overflow.call_deferred(0)


# ---------- 给内容脚本 / 校验场景用的句柄 API ----------

## 页签数量（[TabContainer] 自带方法的别名，读起来更顺）。
func tab_count() -> int:
	return get_tab_count()


## 当前所有被选中的选择项编号（升序）。
func get_selected() -> Array[int]:
	var result: Array[int] = []
	for id in _states:
		if str(_states[id]["kind"]) == "toggle" and bool(_states[id]["selected"]):
			result.append(int(id))
	result.sort()
	return result


## 某个选择项是不是选中状态。
func is_selected(id: int) -> bool:
	return _states.has(id) and bool(_states[id]["selected"])


## 灰显 / 恢复；禁用期间点击无效。嵌套的格子 / 面板块会转交给它们自己处理。
func set_disabled(id: int, disabled: bool) -> void:
	if not _states.has(id):
		return
	_states[id]["disabled"] = disabled
	var node: Variant = _buttons.get(id, null)
	if node == null:
		return
	if node is Button:
		if str(_states[id]["kind"]) == "toggle":
			_refresh_toggle(id)
		else:
			(node as Button).disabled = disabled
		return
	if node.has_method("set_disabled"):
		node.set_disabled(id, disabled)


## 这个按钮这一轮参不参与 [method Era.input]：只有当前显示页签里的按钮才算。
func is_button_active(id: int) -> bool:
	if not _button_tab.has(id):
		return false
	return int(_button_tab[id]) == current_tab


## 整块失效（进下一屏时由引擎调用）：所有页签里的按钮都变灰，隐藏页签里的也一样。
func make_inert() -> void:
	for id in _buttons:
		var node: Variant = _buttons[id]
		if node is Button:
			(node as Button).disabled = true
			(node as Button).modulate = Color(1, 1, 1, 0.45)
		elif node.has_method("make_inert"):
			node.make_inert()


## 已经建好的按钮编号（升序）。
func button_ids() -> Array[int]:
	var result: Array[int] = []
	for id in _states:
		result.append(int(id))
	result.sort()
	return result


## 校验用：按编号取节点（按钮、嵌套格子或嵌套面板块）。
func get_button(id: int) -> Variant:
	return _buttons.get(id, null)


# ---------- 内部：建内容 ----------

## 把一份项列表倒进某个页签。
func _build_items(page: Container, items: Array, tab_index: int) -> void:
	for item in items:
		if not (item is Dictionary):
			continue
		match str(item.get("kind", "")):
			"text":
				_add_text(page, item)
			"cell":
				_add_cell(page, item)
			"button":
				_add_button(page, item, tab_index)
			"toggle":
				_add_toggle(page, item, tab_index)
			"rule":
				_add_rule(page, item)
			"map":
				_add_map(page, item, tab_index)
			"hbox":
				_add_hbox(page, item, tab_index)
			"grid":
				_add_grid(page, item, tab_index)
			"panels":
				_add_panels(page, item, tab_index)


## 普通文字行：走 [TextRow]，主题字体缺字由它自己报。
func _add_text(box: Container, item: Dictionary) -> void:
	var row: Variant = TEXT_ROW_SCENE.instantiate()
	box.add_child(row)
	row.setup(
		str(item.get("text", "")),
		item.get("color", _default_color()),
		int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT))
	)


## 纯文字格：不可点、不带编号，颜色和对齐由引擎传进来。
func _add_cell(box: Container, item: Dictionary) -> void:
	var text := str(item.get("text", ""))
	FontGuard.check(self, text)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT))
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", item.get("color", _default_color()))
	box.add_child(label)


## 动作按钮：显示 [code][编号] 文字[/code]，点了发 [signal picked]。
func _add_button(box: Container, item: Dictionary, tab_index: int) -> void:
	var id := int(item.get("id", -1))
	var text := str(item.get("text", ""))
	if not _accept_id(id, text):
		return
	var button: Variant = BUTTON_ROW_SCENE.instantiate()
	box.add_child(button)
	button.setup(
		text,
		id,
		int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT)),
		bool(item.get("hide_number", false))
	)
	button.picked.connect(_on_picked)
	_states[id] = {"kind": "action", "text": text, "selected": false, "disabled": false}
	_buttons[id] = button
	_button_tab[id] = tab_index


## 选择项：点击只切换自己，不让 [method Era.input] 返回。
func _add_toggle(box: Container, item: Dictionary, tab_index: int) -> void:
	var id := int(item.get("id", -1))
	var text := str(item.get("text", ""))
	if not _accept_id(id, text):
		return
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_pressed.bind(id))
	box.add_child(button)
	_states[id] = {
		"kind": "toggle",
		"text": text,
		"selected": bool(item.get("selected", false)),
		"disabled": bool(item.get("disabled", false)),
	}
	_buttons[id] = button
	_button_tab[id] = tab_index
	_refresh_toggle(id)


## 分割线：按当前页签宽度重复字符。
func _add_rule(box: Container, item: Dictionary) -> void:
	var char := str(item.get("char", "╍"))
	FontGuard.check(self, char)
	var row: Variant = RULE_ROW_SCENE.instantiate()
	box.add_child(row)
	row.setup(char, _rule_count(char))


## 字符画：复用 [AsciiMapRow] 的画法（跟面板块里 map 项一致）。
func _add_map(box: Container, item: Dictionary, tab_index: int) -> void:
	var map: Variant = ASCII_MAP_ROW_SCENE.instantiate()
	box.add_child(map)
	map.setup(item.get("rows", []), item.get("colors", []), item.get("color", _default_color()))
	map.picked.connect(_on_picked)
	for id in map.button_ids():
		_register_node(int(id), map, tab_index)


## 横排段：段里的项从左到右排。
func _add_hbox(box: Container, item: Dictionary, tab_index: int) -> void:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", int(item.get("separation", 0)))
	hbox.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(hbox)
	for child in item.get("items", []):
		if not (child is Dictionary):
			continue
		match str(child.get("kind", "")):
			"text":
				_add_inline_text(hbox, child)
			"cell":
				_add_inline_text(hbox, child)
			"button":
				_add_button(hbox, child, tab_index)
			"toggle":
				_add_toggle(hbox, child, tab_index)
			"rule":
				_add_rule(hbox, child)


## 横排段里的文字：用 [Label]（不抢宽度，段自己决定长短）。
func _add_inline_text(box: Container, item: Dictionary) -> void:
	var text := str(item.get("text", ""))
	FontGuard.check(self, text)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.horizontal_alignment = int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT))
	label.add_theme_color_override("font_color", item.get("color", _default_color()))
	box.add_child(label)


## 嵌在页签里的格子：GridRow 已经在 [code]Era.grid[/code] 的提交路径里建好，这里只挂上去。
func _add_grid(box: Container, item: Dictionary, tab_index: int) -> void:
	var grid: Variant = item.get("grid", null)
	if grid == null or not (grid is Control):
		push_warning("Era：页签里的格子节点无效，已跳过")
		return
	box.add_child(grid)
	for id in grid.button_ids():
		_register_node(int(id), grid, tab_index)


## 嵌在页签里的面板块：节点由 [code]Era.panels[/code] 的提交路径建好，进树以后再 build()
## （[TextRow] 之类的行部件用 @onready 拿子节点，必须先挂进场景树）。
func _add_panels(box: Container, item: Dictionary, tab_index: int) -> void:
	var block: Variant = item.get("block", null)
	if block == null or not (block is Control):
		push_warning("Era：页签里的面板块节点无效，已跳过")
		return
	box.add_child(block)
	block.build(item.get("panels", []))
	for id in block.button_ids():
		_register_node(int(id), block, tab_index)


# ---------- 内部：状态与登记 ----------

## 编号体检：负数 / 同一块里重复 → 警告并跳过（跟格子里的 _states 去重一致）。
func _accept_id(id: int, text: String) -> bool:
	if id < 0:
		push_warning("Era：页签块里的按钮编号是负数（%d），已跳过" % id)
		return false
	if _states.has(id):
		push_warning("Era：页签块里的按钮编号 %d 重复了，已跳过" % id)
		return false
	FontGuard.check(self, text)
	return true


## 登记一个由别的部件（字符画 / 嵌套格子 / 嵌套面板块）建好的按钮编号。
func _register_node(id: int, node: Variant, tab_index: int) -> void:
	if id < 0:
		push_warning("Era：页签块里的按钮编号是负数（%d），已跳过" % id)
		return
	if _states.has(id):
		push_warning("Era：页签块里的按钮编号 %d 重复了，已跳过" % id)
		return
	_states[id] = {"kind": "action", "text": "", "selected": false, "disabled": false}
	_buttons[id] = node
	_button_tab[id] = tab_index


func _on_pressed(id: int) -> void:
	if not _states.has(id):
		return
	if bool(_states[id]["disabled"]):
		return
	if str(_states[id]["kind"]) == "toggle":
		var selected := not bool(_states[id]["selected"])
		_states[id]["selected"] = selected
		_refresh_toggle(id)
		toggled.emit(id, selected)
	else:
		picked.emit(id)


func _on_picked(id: int) -> void:
	picked.emit(id)


## 选择项配色：选中＝青、未选＝白、禁用＝灰。
func _refresh_toggle(id: int) -> void:
	var button: Variant = _buttons.get(id, null)
	if not (button is Button):
		return
	var state: Dictionary = _states[id]
	(button as Button).disabled = bool(state["disabled"])
	if bool(state["disabled"]):
		(button as Button).add_theme_color_override("font_color", _dim_color())
	elif bool(state["selected"]):
		(button as Button).add_theme_color_override("font_color", _accent_color())
	else:
		(button as Button).add_theme_color_override("font_color", _default_color())


# ---------- 内部：死框 ------------------------------------------

## 页签条高度。
## [br][br]
## 不用 [code]get_tab_bar().get_combined_minimum_size()[/code]：TabBar 是 TabContainer
## 构造时就建好的，它缓存的最小高度还是“进树前用引擎默认主题”算出来的旧值，
## 构建这一刻读到会偏大。这里按主题的字高 + 页签样式留白自己算，跟布局结果一致。
func _tab_bar_height() -> float:
	var font: Font = get_theme_default_font()
	if font == null:
		return TAB_BAR_FALLBACK
	var height := font.get_height(get_theme_default_font_size())
	var style := get_theme_stylebox("tab_selected")
	if style == null:
		return height
	return height + style.get_minimum_size().y


## 面板样式留给内容的上下留白（跟页签条一起决定死框的总高）。
func _panel_padding() -> float:
	var style := get_theme_stylebox("panel")
	if style == null:
		return 0.0
	return style.get_margin(SIDE_TOP) + style.get_margin(SIDE_BOTTOM)


## 切到某个页签时补一次溢出检查（隐藏页签量不准，见 [method _check_overflow]）。
func _on_tab_changed(index: int) -> void:
	_check_overflow.call_deferred(index)


## 内容放不下时警告一次（页签块本身固定大小，超出部分会被裁掉）。
## [br][br]
## 只量“当前显示”的页签：隐藏页签的布局宽度是 0，文字会按 0 宽度折行，
## 最小高度会虚高好几倍，量出来只会误报。等它被切到前台再量；
## 同一个页签只报一次。
func _check_overflow(index: int) -> void:
	if not is_inside_tree() or _warned_tabs.has(index):
		return
	# 等页签真正排好版（宽度非 0）再量
	var waited := 0
	while waited < 5:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var current: Variant = get_tab_control(index)
		if current is Control and (current as Control).size.x > 0.0:
			break
		waited += 1
	if not is_inside_tree() or _warned_tabs.has(index):
		return
	var page: Variant = get_tab_control(index)
	if page == null or not (page is Control) or not (page as Control).is_visible_in_tree():
		return
	var box: Variant = (page as Control).get_child(0)
	if box == null or not is_instance_valid(box):
		return
	var need: float = (box as Control).get_combined_minimum_size().y
	var limit := float(_rows) * LINE_PITCH
	if need <= limit + 0.5:
		return
	_warned_tabs[index] = true
	var title := _titles[index] if index >= 0 and index < _titles.size() else ""
	push_warning("Era：页签「%s」内容高度 %.0f 超出死框 %.0f，已裁剪" % [title, need, limit])


## 分隔线要重复几次：按当前页签的可用宽度算。
func _rule_count(char: String) -> int:
	if char.is_empty():
		return 0
	var font: Font = get_theme_default_font()
	if font == null or _content_width <= 0.0:
		return 144
	var char_width := font.get_string_size(
		char, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_default_font_size()
	).x
	if char_width <= 0.0:
		return 144
	var usable := maxf(_content_width - RULE_PADDING, char_width)
	return maxi(1, int(floor(usable / char_width)))


func _default_color() -> Color:
	return _palette.normal if _palette != null else DEFAULT_COLOR


func _dim_color() -> Color:
	return _palette.dim if _palette != null else DEFAULT_COLOR


func _accent_color() -> Color:
	return _palette.accent if _palette != null else DEFAULT_COLOR
