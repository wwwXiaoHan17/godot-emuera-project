extends Control
## PanelBlock，EraFlet 面板块
##
## 一块“画布”：面板用绝对坐标摆放，整块高度由面板声明的行数决定
## （取所有面板里最长的行数 × 26px，再减掉最后一行后面不需要的 4px 间距），
## 这样跟在后面的文字行仍然落在 26px 的同一套行距上。
## [br][br]
## 面板内容默认竖排（VBox，行距 4px）；横排用 hbox 项（HBox，间距可调）。
## 按钮（包括地图里的数字按钮）点击后发 [signal picked]，编号交给引擎。
## [br][br]
## 项的类型：[code]text[/code] 文字、[code]cell[/code] 纯文字格、[code]button[/code] 动作按钮、
## [code]toggle[/code] 可切换按钮、[code]rule[/code] 分割线、[code]map[/code] 字符画、
## [code]hbox[/code] 横排段、[code]grid[/code] 预建好的 GridRow（[code]Era.grid[/code] 嵌在面板里）、
## [code]panels[/code] 预建好的 PanelBlock。

## 面板里的按钮被点了，[param id] 是按钮编号。
signal picked(id: int)

## 面板里的选择项被点了；内容可以接这个信号处理互斥、上限等业务规则。
signal toggled(id: int, selected: bool)

const TEXT_ROW_SCENE := preload("res://scripts/engine/ui/rows/text_row.tscn")
const BUTTON_ROW_SCENE := preload("res://scripts/engine/ui/rows/button_row.tscn")
const RULE_ROW_SCENE := preload("res://scripts/engine/ui/rows/rule_row.tscn")
const ASCII_MAP_ROW_SCENE := preload("res://scripts/engine/ui/rows/ascii_map_row.tscn")
const FontGuard := preload("res://scripts/engine/ui/font_guard.gd")

## 一行文字的行距（22px 行高 + 4px 间距）。
const LINE_PITCH := 26.0
const LINE_GAP := 4.0
## 算分割线字数时，给面板留白预留的余量。
const RULE_PADDING := 16.0
## 没传颜色时的默认文字颜色（跟 [AsciiMapRow] 一致）。
const DEFAULT_COLOR := Color(0.78, 0.78, 0.78)

var _buttons: Dictionary = {}   # id -> 按钮节点（ButtonRow / AsciiMapRow / 嵌套的 GridRow、PanelBlock）
var _ids: Array[int] = []
var _states: Dictionary = {}    # id -> {kind, text, selected, disabled}（只有选择项用得到）
var _max_rows := 0


## 构建整块面板。
## [br][br]
## [param panels] 每项：[code]{x, y, w, h, rows, items: [...]}[/code]；
## items 里每项是 [code]{kind: "text"/"cell"/"button"/"toggle"/"rule"/"hbox"/"map"/"grid"/"panels", ...}[/code]。
func build(panels: Array) -> void:
	for panel in panels:
		if not (panel is Dictionary):
			continue
		_max_rows = maxi(_max_rows, int(panel.get("rows", 0)))
		var width := int(panel.get("w", 100))
		var height := int(panel.get("h", 100))
		var frame := PanelContainer.new()
		frame.name = "Panel%d" % get_child_count()
		frame.position = Vector2(int(panel.get("x", 0)), int(panel.get("y", 0)))
		frame.custom_minimum_size = Vector2(width, height)
		frame.size = Vector2(width, height)
		frame.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		frame.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(frame)

		# 面板是“死框”：内容放进一个会裁剪的 Control 里，面板不会因为内容多而变大。
		var clip := Control.new()
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_PASS
		frame.add_child(clip)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", int(LINE_GAP))
		clip.add_child(box)
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_build_items(box, panel.get("items", []), float(width) - RULE_PADDING)

		_check_overflow_later.call_deferred(frame.get_index(), box, clip)
	if _max_rows > 0:
		custom_minimum_size.y = _max_rows * LINE_PITCH - LINE_GAP


## 面板内容放不下时警告一次（面板本身固定大小，超出部分会被裁掉）。
func _check_overflow_later(index: int, box: VBoxContainer, clip: Control) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return      # 这一帧里被 clear() 拿掉了，不用再警告
	await get_tree().process_frame
	if not is_inside_tree() or not is_instance_valid(box) or not is_instance_valid(clip):
		return
	var need := box.get_combined_minimum_size()
	var available := clip.size
	# 还没排版、或者整块被藏在没选中的页签里时，可用尺寸是 0，量不出真话，跳过。
	if available.x <= 0.0 or available.y <= 0.0:
		return
	if need.x > available.x + 0.5 or need.y > available.y + 0.5:
		push_warning(
			"PanelBlock：面板 %d 的内容超出面板（需要 %.0f x %.0f，可用 %.0f x %.0f），超出部分会被裁掉"
			% [index, need.x, need.y, available.x, available.y]
		)


## 已经建好的按钮编号（升序）。
func button_ids() -> Array[int]:
	var result := _ids.duplicate()
	result.sort()
	return result


## 校验用：按编号取按钮节点。
func get_button(id: int) -> Variant:
	return _buttons.get(id, null)


## 面板里所有被选中的选择项编号（升序）。
func get_selected() -> Array[int]:
	var result: Array[int] = []
	for id in _states:
		if bool(_states[id]["selected"]):
			result.append(int(id))
	result.sort()
	return result


## 某个选择项是不是选中状态。
func is_selected(id: int) -> bool:
	return _states.has(id) and bool(_states[id]["selected"])


## 灰显 / 恢复；禁用期间点击无效。嵌套的格子会转交给它自己处理。
func set_disabled(id: int, disabled: bool) -> void:
	if _states.has(id):
		_states[id]["disabled"] = disabled
	var node: Variant = _buttons.get(id, null)
	if node == null:
		return
	if node is Button:
		if _states.has(id) and str(_states[id]["kind"]) == "toggle":
			_refresh_toggle(id)
		else:
			(node as Button).disabled = disabled
		return
	if node.has_method("set_disabled"):
		node.set_disabled(id, disabled)


## 输入结束后由引擎调用：整块按钮失效（跟别的行部件一致）。
func make_inert() -> void:
	for node in _buttons.values():
		if node.has_method("make_inert"):
			node.make_inert()
		elif node is Button:
			(node as Button).disabled = true


# ---------- 内部 ----------

func _build_items(box: Container, items: Array, content_width: float) -> void:
	for item in items:
		if not (item is Dictionary):
			continue
		match str(item.get("kind", "")):
			"text":
				var row: Variant = TEXT_ROW_SCENE.instantiate()
				box.add_child(row)
				row.setup(
					str(item.get("text", "")),
					item.get("color", DEFAULT_COLOR),
					int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT))
				)
			"cell":
				_add_cell(box, item)
			"button":
				_add_button(box, item)
			"toggle":
				_add_toggle(box, item)
			"rule":
				_add_rule(box, item, content_width)
			"hbox":
				_add_hbox(box, item, content_width)
			"map":
				_add_map(box, item)
			"grid":
				_add_grid(box, item)
			"panels":
				_add_panels(box, item)


## 纯文字格：不可点、不带编号，颜色和对齐由引擎传进来。
func _add_cell(box: Container, item: Dictionary) -> void:
	var text := str(item.get("text", ""))
	FontGuard.check(self, text)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT))
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", item.get("color", DEFAULT_COLOR))
	box.add_child(label)


## 分割线：按面板内容宽度重复字符。
func _add_rule(box: Container, item: Dictionary, content_width: float) -> void:
	var char := str(item.get("char", "╍"))
	FontGuard.check(self, char)
	var node: Variant = RULE_ROW_SCENE.instantiate()
	box.add_child(node)
	node.setup(char, _rule_count(char, content_width))


func _add_hbox(box: Container, item: Dictionary, content_width: float) -> void:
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
				_add_button(hbox, child)
			"toggle":
				_add_toggle(hbox, child)
			"rule":
				_add_rule(hbox, child, content_width)


## 横排段里的文字：用 [Label]（不抢宽度，段自己决定长短）。
func _add_inline_text(box: Container, item: Dictionary) -> void:
	var text := str(item.get("text", ""))
	FontGuard.check(self, text)
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	label.horizontal_alignment = int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT))
	label.add_theme_color_override("font_color", item.get("color", DEFAULT_COLOR))
	box.add_child(label)


func _add_button(box: Container, item: Dictionary) -> void:
	var row: Variant = BUTTON_ROW_SCENE.instantiate()
	box.add_child(row)
	row.setup(
		str(item.get("text", "")),
		int(item.get("id", -1)),
		int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT)),
		bool(item.get("hide_number", false))
	)
	row.picked.connect(_on_picked)
	_register(int(item.get("id", -1)), row)


## 选择项：点击只切换自己，不让 [method Era.input] 返回。
func _add_toggle(box: Container, item: Dictionary) -> void:
	var id := int(item.get("id", -1))
	var text := str(item.get("text", ""))
	FontGuard.check(self, text)
	if id < 0:
		push_warning("PanelBlock：按钮编号是负数")
		return
	if _buttons.has(id):
		push_warning("PanelBlock：按钮编号 %d 重复了" % id)
		return
	var button := Button.new()
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_toggle_pressed.bind(id))
	box.add_child(button)
	_buttons[id] = button
	_ids.append(id)
	_states[id] = {
		"kind": "toggle",
		"text": text,
		"selected": bool(item.get("selected", false)),
		"disabled": bool(item.get("disabled", false)),
	}
	_refresh_toggle(id)


func _add_map(box: Container, item: Dictionary) -> void:
	var map: Variant = ASCII_MAP_ROW_SCENE.instantiate()
	box.add_child(map)
	map.setup(
		item.get("rows", []),
		item.get("colors", []),
		item.get("color", DEFAULT_COLOR)
	)
	map.picked.connect(_on_picked)
	for id in map.button_ids():
		_register(int(id), map)


## 嵌在面板里的格子：GridRow 已经在 [code]Era.grid[/code] 的提交路径里建好，这里只挂上去。
func _add_grid(box: Container, item: Dictionary) -> void:
	var grid: Variant = item.get("grid", null)
	if grid == null or not (grid is Control):
		push_warning("PanelBlock：格子节点无效，已跳过")
		return
	box.add_child(grid)
	for id in grid.button_ids():
		_register(int(id), grid)


## 嵌在面板里的面板块：PanelBlock 已经在 [code]Era.panels[/code] 的提交路径里建好，这里只挂上去。
func _add_panels(box: Container, item: Dictionary) -> void:
	var block: Variant = item.get("block", null)
	if block == null or not (block is Control):
		push_warning("PanelBlock：面板块节点无效，已跳过")
		return
	box.add_child(block)
	for id in block.button_ids():
		_register(int(id), block)


func _register(id: int, node: Variant) -> void:
	if id < 0:
		push_warning("PanelBlock：按钮编号是负数")
		return
	if _buttons.has(id):
		push_warning("PanelBlock：按钮编号 %d 重复了" % id)
		return
	_buttons[id] = node
	_ids.append(id)


func _rule_count(char: String, content_width: float) -> int:
	if char.is_empty():
		return 0
	var font: Font = get_theme_default_font()
	if font == null or content_width <= 0.0:
		return 144
	var char_width := font.get_string_size(
		char, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_default_font_size()
	).x
	if char_width <= 0.0:
		return 144
	return maxi(1, int(floor(content_width / char_width)))


func _on_toggle_pressed(id: int) -> void:
	if not _states.has(id) or bool(_states[id]["disabled"]):
		return
	var selected := not bool(_states[id]["selected"])
	_states[id]["selected"] = selected
	_refresh_toggle(id)
	toggled.emit(id, selected)


## 选择项配色：选中＝青、未选＝白、禁用＝灰。
func _refresh_toggle(id: int) -> void:
	var button: Variant = _buttons.get(id, null)
	if not (button is Button):
		return
	var palette := load("res://scripts/engine/ui/era_palette.tres") as EraPalette
	var state: Dictionary = _states[id]
	(button as Button).disabled = bool(state["disabled"])
	if bool(state["disabled"]):
		(button as Button).add_theme_color_override("font_color", palette.dim if palette != null else DEFAULT_COLOR)
	elif bool(state["selected"]):
		(button as Button).add_theme_color_override("font_color", palette.accent if palette != null else DEFAULT_COLOR)
	else:
		(button as Button).add_theme_color_override("font_color", palette.normal if palette != null else DEFAULT_COLOR)


func _on_picked(id: int) -> void:
	picked.emit(id)
