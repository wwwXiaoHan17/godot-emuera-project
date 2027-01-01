class_name AsciiPixelEditor
extends Control
## ASCII 字符图集的像素画编辑器。
## 
## 在编辑器里按 F6 单独运行，用来画新的字符格，或者打开现有图集逐格修改。[br]
## 画完可以直接覆盖原图集，也可以另存成新的 PNG，或者在现有图集末尾追加新字符。
## [br]
## 存盘约定：读入图集时记下它的底色和墨迹色，工具写出来的空格和墨迹都沿用这两个颜色，导出的图才和原图一个样。[br]
## 底色不透明时，保存前会把残留的全透明纹素统一成底色；没有原图可学时，墨迹是白色不透明，空格是透明黑。[br]
## 保存格式沿用原图的格式，并保证 `.import` 是无损加关闭 mipmap，否则字形会被压缩糊掉。
## [br]
## 界面分成六块：顶部菜单栏、菜单栏下的工具栏、左侧画笔栏、中间字符条与画布、右侧属性面板、底部状态栏。[br]
## 字符条里点一下选中某一格，按住某一格拖到另一格上可以调换字符在图集里的顺序。[br]
## 快捷键：Ctrl+N 新建空白字符格，Ctrl+O 打开，Ctrl+S 覆盖保存，Ctrl+Shift+S 另存为，Ctrl+Z 撤销，Ctrl+Y 重做，[br]
## Ctrl+X、Ctrl+C、Ctrl+V 剪切、复制、粘贴当前格，Delete 清空当前格，Ctrl+Delete 删除当前格，B 铅笔，E 橡皮，方向键换格，[br]
## Ctrl+加号与 Ctrl+减号缩放，Ctrl+0 适应窗口，Ctrl+单引号开关网格。

## 默认墨迹颜色，没有原图可学时用。
const INK_COLOR := Color(1.0, 1.0, 1.0, 1.0)
## 默认空格颜色，没有原图可学时用。
const EMPTY_COLOR := Color(0.0, 0.0, 0.0, 0.0)
## 撤销栈上限。
const MAX_UNDO := 64
## 启动时默认载入的图集。
const DEFAULT_ATLAS_PATH := "res://assets/shaders/ascii_unified/atlas/fill_ascii_8x8.png"
## 字符条固定高度。
const STRIP_HEIGHT := 120.0
## 缩放下限。
const MIN_ZOOM := 4.0
## 缩放上限。
const MAX_ZOOM := 64.0
## 一次缩放步长。
const ZOOM_STEP := 4.0
## 单格边长上限。
const MAX_CELL_SIDE := 64.0
## 界面字号。
const FONT_SIZE := 16
## 图标按钮的边长。
const BUTTON_SIDE := 32.0
## 右侧属性面板宽度。
const DOCK_WIDTH := 300.0
## 适应窗口时画布四周留的余量。
const FIT_MARGIN := 24.0

## 菜单栏、工具栏和状态栏的底色。
const COLOR_BAR := Color("#2b2b2b")
## 面板底色。
const COLOR_PANEL := Color("#323232")
## 面板标题底色。
const COLOR_PANEL_HEADER := Color("#3c3c3c")
## 画布区底色。
const COLOR_WORKSPACE := Color("#1e1e1e")
## 分隔线颜色。
const COLOR_LINE := Color("#1a1a1a")
## 正文颜色。
const COLOR_TEXT := Color("#d8d8d8")
## 高亮文字颜色。
const COLOR_TEXT_BRIGHT := Color("#ffffff")
## 次要文字颜色。
const COLOR_TEXT_DIM := Color("#9c9c9c")
## 强调色。
const COLOR_ACCENT := Color("#2f7de1")
## 强调色悬停态。
const COLOR_ACCENT_HOVER := Color("#4a90e8")
## 按钮悬停底色。
const COLOR_BUTTON_HOVER := Color("#454545")
## 带文字的按钮的底色。
const COLOR_BUTTON := Color("#3c3c3c")
## 按钮按下底色。
const COLOR_BUTTON_PRESSED := Color("#585858")
## 输入框底色。
const COLOR_FIELD := Color("#1f1f1f")
## 输入框边框颜色。
const COLOR_FIELD_BORDER := Color("#4a4a4a")
## 滚动条滑块颜色。
const COLOR_SCROLL := Color("#5c5c5c")
## 滚动条滑块悬停颜色。
const COLOR_SCROLL_HOVER := Color("#7a7a7a")
## 提示框底色。
const COLOR_TOOLTIP := Color("#262626")

## 当前画笔。
enum Tool {
	PENCIL,
	ERASER,
}

## 菜单、按钮和快捷键共用的动作。
enum Action {
	NONE,
	NEW,
	OPEN,
	LOAD,
	SAVE,
	SAVE_AS,
	UNDO,
	REDO,
	CUT,
	COPY,
	PASTE,
	CLEAR_CELL,
	DELETE_CELL,
	APPEND_CELL,
	SELECT_PREV,
	SELECT_NEXT,
	SELECT_UP,
	SELECT_DOWN,
	ZOOM_IN,
	ZOOM_OUT,
	ZOOM_FIT,
	TOGGLE_GRID,
	TOOL_PENCIL,
	TOOL_ERASER,
}

## 动作的显示名。
const ACTION_LABELS := {
	Action.NEW: "新建空白字符格",
	Action.OPEN: "打开图集",
	Action.LOAD: "载入",
	Action.SAVE: "覆盖保存",
	Action.SAVE_AS: "另存为",
	Action.UNDO: "撤销",
	Action.REDO: "重做",
	Action.CUT: "剪切当前格",
	Action.COPY: "复制当前格",
	Action.PASTE: "粘贴到当前格",
	Action.CLEAR_CELL: "清空当前格",
	Action.DELETE_CELL: "删除当前格",
	Action.APPEND_CELL: "追加新字符",
	Action.SELECT_PREV: "上一格",
	Action.SELECT_NEXT: "下一格",
	Action.SELECT_UP: "上一行",
	Action.SELECT_DOWN: "下一行",
	Action.ZOOM_IN: "放大",
	Action.ZOOM_OUT: "缩小",
	Action.ZOOM_FIT: "适应窗口",
	Action.TOGGLE_GRID: "显示网格",
	Action.TOOL_PENCIL: "铅笔",
	Action.TOOL_ERASER: "橡皮",
}

## 动作的快捷键，每项依次是动作、键码、是否带 Ctrl、是否带 Shift。
const ACTION_KEYS := [
	[Action.NEW, KEY_N, true, false],
	[Action.OPEN, KEY_O, true, false],
	[Action.SAVE, KEY_S, true, false],
	[Action.SAVE_AS, KEY_S, true, true],
	[Action.UNDO, KEY_Z, true, false],
	[Action.REDO, KEY_Y, true, false],
	[Action.REDO, KEY_Z, true, true],
	[Action.CUT, KEY_X, true, false],
	[Action.COPY, KEY_C, true, false],
	[Action.PASTE, KEY_V, true, false],
	[Action.CLEAR_CELL, KEY_DELETE, false, false],
	[Action.CLEAR_CELL, KEY_BACKSPACE, false, false],
	[Action.DELETE_CELL, KEY_DELETE, true, false],
	[Action.DELETE_CELL, KEY_BACKSPACE, true, false],
	[Action.SELECT_PREV, KEY_LEFT, false, false],
	[Action.SELECT_NEXT, KEY_RIGHT, false, false],
	[Action.SELECT_UP, KEY_UP, false, false],
	[Action.SELECT_DOWN, KEY_DOWN, false, false],
	[Action.ZOOM_IN, KEY_EQUAL, true, false],
	[Action.ZOOM_IN, KEY_KP_ADD, true, false],
	[Action.ZOOM_OUT, KEY_MINUS, true, false],
	[Action.ZOOM_OUT, KEY_KP_SUBTRACT, true, false],
	[Action.ZOOM_FIT, KEY_0, true, false],
	[Action.TOGGLE_GRID, KEY_APOSTROPHE, true, false],
	[Action.TOOL_PENCIL, KEY_B, false, false],
	[Action.TOOL_ERASER, KEY_E, false, false],
]

## 右侧面板里列出来的快捷键。
const HINT_ACTIONS := [
	Action.NEW,
	Action.OPEN,
	Action.SAVE,
	Action.SAVE_AS,
	Action.UNDO,
	Action.REDO,
	Action.CUT,
	Action.COPY,
	Action.PASTE,
	Action.CLEAR_CELL,
	Action.DELETE_CELL,
	Action.SELECT_PREV,
	Action.SELECT_NEXT,
	Action.TOOL_PENCIL,
	Action.TOOL_ERASER,
	Action.ZOOM_IN,
	Action.ZOOM_OUT,
	Action.ZOOM_FIT,
	Action.TOGGLE_GRID,
]

var _atlas: Image
var _atlas_path: String = ""
var _source_format: Image.Format = Image.FORMAT_RGBA8
var _cell_size: Vector2i = Vector2i(8, 8)
var _empty_color: Color = EMPTY_COLOR
var _ink_color: Color = INK_COLOR
var _selected: int = 0
var _tool: Tool = Tool.PENCIL
var _zoom: float = 24.0
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []
var _clipboard: Image

var _canvas: PixelCanvas
var _canvas_scroll: ScrollContainer
var _strip: CellStrip
var _path_edit: LineEdit
var _width_spin: SpinBox
var _height_spin: SpinBox
var _zoom_spin: SpinBox
var _pencil_button: Button
var _eraser_button: Button
var _grid_button: Button
var _swatches: SwatchPair
var _undo_button: Button
var _redo_button: Button
var _paste_button: Button
var _status: Label
var _atlas_info: Label
var _cell_info: Label
var _cursor_info: Label
var _zoom_info: Label
var _doc_tab: Label
var _load_dialog: FileDialog
var _save_dialog: FileDialog
var _new_dialog: AcceptDialog
var _new_width_spin: SpinBox
var _new_height_spin: SpinBox
var _delete_dialog: AcceptDialog
var _delete_message: Label


func _ready() -> void:
	_build_ui()
	if FileAccess.file_exists(DEFAULT_ATLAS_PATH):
		_load_atlas(DEFAULT_ATLAS_PATH)
	else:
		_new_blank_atlas()
		_set_status("没有找到默认图集，已新建空白图集。填路径后点「载入」可以打开现有图集。")
	get_viewport().gui_release_focus.call_deferred()


## 处理没有被输入框吃掉的按键。
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	var action := _action_for_key(key)
	if action == Action.NONE:
		return
	var repeatable := action in [Action.SELECT_PREV, Action.SELECT_NEXT, Action.SELECT_UP, Action.SELECT_DOWN]
	if key.echo and not repeatable:
		return
	_do_action(action)
	accept_event()


## 按键换成动作。
## [param key]：按键事件。
func _action_for_key(key: InputEventKey) -> Action:
	if key.alt_pressed:
		return Action.NONE
	var code := key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	for entry: Array in ACTION_KEYS:
		if entry[1] != code:
			continue
		if key.ctrl_pressed != entry[2] or key.shift_pressed != entry[3]:
			continue
		return entry[0]
	return Action.NONE


## 执行一个动作。
## [param action]：要执行的动作。
func _do_action(action: Action) -> void:
	match action:
		Action.NEW:
			_open_new_dialog()
		Action.OPEN:
			_load_dialog.popup()
		Action.LOAD:
			_load_atlas("")
		Action.SAVE:
			_save_overwrite()
		Action.SAVE_AS:
			_save_dialog.popup()
		Action.UNDO:
			_undo()
		Action.REDO:
			_redo()
		Action.CUT:
			_cut_cell()
		Action.COPY:
			_copy_cell()
		Action.PASTE:
			_paste_cell()
		Action.CLEAR_CELL:
			_clear_cell()
		Action.DELETE_CELL:
			_delete_cell()
		Action.APPEND_CELL:
			_append_cell()
		Action.SELECT_PREV:
			_select_offset(-1)
		Action.SELECT_NEXT:
			_select_offset(1)
		Action.SELECT_UP:
			_select_offset(-_cols())
		Action.SELECT_DOWN:
			_select_offset(_cols())
		Action.ZOOM_IN:
			_set_zoom(_zoom + ZOOM_STEP)
		Action.ZOOM_OUT:
			_set_zoom(_zoom - ZOOM_STEP)
		Action.ZOOM_FIT:
			_zoom_to_fit()
		Action.TOGGLE_GRID:
			_toggle_grid()
		Action.TOOL_PENCIL:
			_set_tool(Tool.PENCIL)
		Action.TOOL_ERASER:
			_set_tool(Tool.ERASER)


## 构建全部界面。
func _build_ui() -> void:
	theme = EditorTheme.build()
	# 对话框要先建好，下面几个工具栏会直接引用它们
	_build_dialogs()

	var background := ColorRect.new()
	background.color = COLOR_PANEL
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	root.add_child(_build_menu_bar())
	root.add_child(_build_tool_bar())
	root.add_child(_build_body())
	root.add_child(_build_status_bar())


## 构建打开、另存为、新建空白字符格和删除字符格四个对话框。
func _build_dialogs() -> void:
	_load_dialog = FileDialog.new()
	_load_dialog.title = "打开图集"
	_load_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_load_dialog.access = FileDialog.ACCESS_RESOURCES
	_load_dialog.filters = PackedStringArray(["*.png ; PNG 图集"])
	_load_dialog.file_selected.connect(_load_atlas)
	add_child(_load_dialog)

	_save_dialog = FileDialog.new()
	_save_dialog.title = "另存为"
	_save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_save_dialog.access = FileDialog.ACCESS_RESOURCES
	_save_dialog.filters = PackedStringArray(["*.png ; PNG 图集"])
	_save_dialog.file_selected.connect(_save_as)
	add_child(_save_dialog)

	_new_dialog = AcceptDialog.new()
	_new_dialog.title = "新建空白字符格"
	_new_dialog.ok_button_text = "创建"
	var cancel_button := _new_dialog.add_cancel_button("取消")
	_new_dialog.get_ok_button().add_theme_stylebox_override("normal", EditorTheme.flat_box(COLOR_BUTTON, 3, 8.0, 4.0))
	cancel_button.add_theme_stylebox_override("normal", EditorTheme.flat_box(COLOR_BUTTON, 3, 8.0, 4.0))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 8)
	var x_label := Label.new()
	x_label.text = "格宽 X（像素）"
	_new_width_spin = _make_spin(1.0, MAX_CELL_SIDE, 8.0)
	var y_label := Label.new()
	y_label.text = "格高 Y（像素）"
	_new_height_spin = _make_spin(1.0, MAX_CELL_SIDE, 8.0)
	grid.add_child(x_label)
	grid.add_child(_new_width_spin)
	grid.add_child(y_label)
	grid.add_child(_new_height_spin)
	_new_dialog.add_child(grid)
	_new_dialog.register_text_enter(_new_width_spin.get_line_edit())
	_new_dialog.register_text_enter(_new_height_spin.get_line_edit())
	_new_dialog.confirmed.connect(_on_new_cell_confirmed)
	add_child(_new_dialog)

	_delete_dialog = AcceptDialog.new()
	_delete_dialog.title = "删除字符格"
	_delete_dialog.ok_button_text = "删除"
	var delete_cancel := _delete_dialog.add_cancel_button("取消")
	_delete_dialog.get_ok_button().add_theme_stylebox_override("normal", EditorTheme.flat_box(COLOR_BUTTON, 3, 8.0, 4.0))
	delete_cancel.add_theme_stylebox_override("normal", EditorTheme.flat_box(COLOR_BUTTON, 3, 8.0, 4.0))
	_delete_message = Label.new()
	_delete_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_delete_message.custom_minimum_size = Vector2(360.0, 0.0)
	_delete_dialog.add_child(_delete_message)
	_delete_dialog.confirmed.connect(_on_delete_confirmed)
	add_child(_delete_dialog)


## 构建菜单栏。
func _build_menu_bar() -> Control:
	var panel := _make_bar_panel(false, true)
	var bar := MenuBar.new()
	bar.focus_mode = Control.FOCUS_NONE

	var file_menu := _add_menu(bar, "文件")
	_add_menu_item(file_menu, Action.NEW)
	_add_menu_item(file_menu, Action.OPEN)
	file_menu.add_separator()
	_add_menu_item(file_menu, Action.SAVE)
	_add_menu_item(file_menu, Action.SAVE_AS)

	var edit_menu := _add_menu(bar, "编辑")
	_add_menu_item(edit_menu, Action.UNDO)
	_add_menu_item(edit_menu, Action.REDO)
	edit_menu.add_separator()
	_add_menu_item(edit_menu, Action.CUT)
	_add_menu_item(edit_menu, Action.COPY)
	_add_menu_item(edit_menu, Action.PASTE)
	edit_menu.add_separator()
	_add_menu_item(edit_menu, Action.CLEAR_CELL)
	_add_menu_item(edit_menu, Action.DELETE_CELL)
	_add_menu_item(edit_menu, Action.APPEND_CELL)

	var view_menu := _add_menu(bar, "视图")
	_add_menu_item(view_menu, Action.ZOOM_IN)
	_add_menu_item(view_menu, Action.ZOOM_OUT)
	_add_menu_item(view_menu, Action.ZOOM_FIT)
	view_menu.add_separator()
	_add_menu_item(view_menu, Action.TOGGLE_GRID)

	panel.add_child(bar)
	return panel


## 构建工具栏。
func _build_tool_bar() -> Control:
	var panel := _make_bar_panel(false, true)
	var margin := _make_margin(8, 5)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)

	bar.add_child(_make_icon_button(&"new", Action.NEW))
	bar.add_child(_make_icon_button(&"open", Action.OPEN))
	bar.add_child(_make_icon_button(&"save", Action.SAVE))
	bar.add_child(_make_icon_button(&"save_as", Action.SAVE_AS))
	bar.add_child(_make_v_line())

	_undo_button = _make_icon_button(&"undo", Action.UNDO)
	_redo_button = _make_icon_button(&"redo", Action.REDO)
	bar.add_child(_undo_button)
	bar.add_child(_redo_button)
	bar.add_child(_make_v_line())

	bar.add_child(_make_icon_button(&"cut", Action.CUT))
	bar.add_child(_make_icon_button(&"copy", Action.COPY))
	_paste_button = _make_icon_button(&"paste", Action.PASTE)
	bar.add_child(_paste_button)
	bar.add_child(_make_v_line())

	bar.add_child(_make_icon_button(&"clear", Action.CLEAR_CELL))
	bar.add_child(_make_icon_button(&"delete", Action.DELETE_CELL))
	bar.add_child(_make_icon_button(&"append", Action.APPEND_CELL))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)

	bar.add_child(_make_label("格宽"))
	_width_spin = _make_spin(1.0, MAX_CELL_SIDE, 8.0)
	_width_spin.value_changed.connect(_on_cell_size_changed)
	bar.add_child(_width_spin)

	bar.add_child(_make_label("格高"))
	_height_spin = _make_spin(1.0, MAX_CELL_SIDE, 8.0)
	_height_spin.value_changed.connect(_on_cell_size_changed)
	bar.add_child(_height_spin)
	bar.add_child(_make_v_line())

	bar.add_child(_make_icon_button(&"zoom_out", Action.ZOOM_OUT))
	_zoom_spin = _make_spin(MIN_ZOOM, MAX_ZOOM, _zoom)
	_zoom_spin.value_changed.connect(_on_zoom_changed)
	bar.add_child(_zoom_spin)
	bar.add_child(_make_icon_button(&"zoom_in", Action.ZOOM_IN))
	bar.add_child(_make_icon_button(&"fit", Action.ZOOM_FIT))
	bar.add_child(_make_v_line())

	_grid_button = _make_toggle_button(&"grid", Action.TOGGLE_GRID)
	_grid_button.button_pressed = true
	_grid_button.toggled.connect(_on_grid_toggled)
	bar.add_child(_grid_button)

	panel.add_child(margin)
	margin.add_child(bar)
	return panel


## 构建中间一整行，左边画笔栏，中间字符条与画布，右边属性面板。
func _build_body() -> Control:
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	body.add_child(_build_tool_palette())
	body.add_child(_build_workspace())
	body.add_child(_build_dock())
	return body


## 构建左侧画笔栏。
func _build_tool_palette() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EditorTheme.side_panel(true))
	var margin := _make_margin(6, 8)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)

	_pencil_button = _make_toggle_button(&"pencil", Action.TOOL_PENCIL)
	_pencil_button.button_pressed = true
	_pencil_button.pressed.connect(_do_action.bind(Action.TOOL_PENCIL))
	column.add_child(_pencil_button)

	_eraser_button = _make_toggle_button(&"eraser", Action.TOOL_ERASER)
	_eraser_button.pressed.connect(_do_action.bind(Action.TOOL_ERASER))
	column.add_child(_eraser_button)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	_swatches = SwatchPair.new()
	_swatches.ink_picked.connect(_do_action.bind(Action.TOOL_PENCIL))
	_swatches.empty_picked.connect(_do_action.bind(Action.TOOL_ERASER))
	column.add_child(_swatches)

	panel.add_child(margin)
	margin.add_child(column)
	return panel


## 构建中间区域，上半是字符条，下半是画布。
func _build_workspace() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", EditorTheme.flat_box(COLOR_WORKSPACE, 0, 0.0, 0.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)
	column.add_child(_build_cell_panel())
	column.add_child(_build_doc_tab())
	column.add_child(_build_canvas_area())
	return panel


## 构建字符条面板。
func _build_cell_panel() -> Control:
	var panel := _make_bar_panel(false, true)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)

	var header := _make_margin(10, 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_make_label("字符格", COLOR_TEXT_BRIGHT))
	_atlas_info = _make_label("", COLOR_TEXT_DIM)
	_atlas_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_atlas_info.clip_text = true
	row.add_child(_atlas_info)
	var append_button := _make_icon_button(&"append", Action.APPEND_CELL)
	append_button.text = _action_label(Action.APPEND_CELL)
	row.add_child(append_button)
	header.add_child(row)
	column.add_child(header)

	_strip = CellStrip.new()
	_strip.custom_minimum_size = Vector2(0.0, STRIP_HEIGHT)
	_strip.tooltip_text = "点一下选中某一格；按住拖到另一格上可以调换字符顺序。"
	_strip.cell_selected.connect(_on_cell_selected)
	_strip.cell_dropped.connect(_on_cell_dropped)
	column.add_child(_strip)

	panel.add_child(column)
	return panel


## 构建画布上方的文档标签，显示当前图集的文件名。
func _build_doc_tab() -> Control:
	var panel := _make_bar_panel(false, false)
	var margin := _make_margin(6, 4)
	var row := HBoxContainer.new()
	var tab := PanelContainer.new()
	var box := EditorTheme.flat_box(COLOR_WORKSPACE, 0, 12.0, 3.0)
	box.border_color = COLOR_ACCENT
	box.border_width_top = 2
	tab.add_theme_stylebox_override("panel", box)
	_doc_tab = _make_label("未命名")
	_doc_tab.clip_text = true
	_doc_tab.custom_minimum_size = Vector2(160.0, 0.0)
	tab.add_child(_doc_tab)
	row.add_child(tab)
	margin.add_child(row)
	panel.add_child(margin)
	return panel


## 构建画布区，画布在窗口里居中，放不下时出滚动条。
func _build_canvas_area() -> Control:
	_canvas_scroll = ScrollContainer.new()
	_canvas_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas = PixelCanvas.new()
	_canvas.stroke_began.connect(_push_undo)
	_canvas.edited.connect(_on_canvas_edited)
	_canvas.hovered.connect(_on_canvas_hovered)
	_canvas.mouse_exited.connect(_on_canvas_hovered.bind(Vector2i(-1, -1)))
	center.add_child(_canvas)
	_canvas_scroll.add_child(center)
	return _canvas_scroll


## 构建右侧属性面板。
func _build_dock() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(DOCK_WIDTH, 0.0)
	panel.add_theme_stylebox_override("panel", EditorTheme.side_panel(false))
	var margin := _make_margin(10, 10)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)

	column.add_child(_make_section_title("图集"))
	_path_edit = LineEdit.new()
	_path_edit.placeholder_text = "res:// 路径，例如 res://assets/shaders/ascii_unified/atlas/fill_ascii_8x8.png"
	_path_edit.tooltip_text = "填好路径按回车载入"
	_path_edit.focus_mode = Control.FOCUS_CLICK
	_path_edit.text_submitted.connect(_load_atlas)
	column.add_child(_path_edit)
	var file_row := HBoxContainer.new()
	file_row.add_theme_constant_override("separation", 6)
	file_row.add_child(_make_text_button(&"open", "浏览…", _load_dialog.popup, _action_tip(Action.OPEN)))
	file_row.add_child(_make_text_button(&"load", "载入", _load_atlas.bind(""), "载入输入框里的路径"))
	column.add_child(file_row)

	column.add_child(_make_section_title("当前字符格"))
	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 6)
	nav_row.add_child(_make_icon_button(&"prev", Action.SELECT_PREV))
	_cell_info = _make_label("")
	_cell_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cell_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nav_row.add_child(_cell_info)
	nav_row.add_child(_make_icon_button(&"next", Action.SELECT_NEXT))
	column.add_child(nav_row)

	column.add_child(_make_section_title("快捷键"))
	column.add_child(_build_shortcut_grid())

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)

	panel.add_child(margin)
	margin.add_child(column)
	return panel


## 构建右侧面板里的快捷键对照表。
func _build_shortcut_grid() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 2)
	for action: Action in HINT_ACTIONS:
		var key_label := _make_label(_primary_shortcut_text(action), COLOR_TEXT_DIM)
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(key_label)
		grid.add_child(_make_label(_action_label(action)))
	return grid


## 构建底部状态栏。
func _build_status_bar() -> Control:
	var panel := _make_bar_panel(true, false)
	var margin := _make_margin(10, 3)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(_status)

	row.add_child(_make_v_line())
	_cursor_info = _make_label("X -  Y -", COLOR_TEXT_DIM)
	row.add_child(_cursor_info)
	row.add_child(_make_v_line())
	_zoom_info = _make_label("", COLOR_TEXT_DIM)
	row.add_child(_zoom_info)

	panel.add_child(margin)
	margin.add_child(row)
	return panel


## 建一个带图标的图标按钮并接到动作上。
## [param icon_name]：图标名。
## [param action]：点击后执行的动作。
func _make_icon_button(icon_name: StringName, action: Action) -> Button:
	var button := _make_button(icon_name, _action_tip(action))
	button.pressed.connect(_do_action.bind(action))
	return button


## 建一个带图标的开关按钮。
## [param icon_name]：图标名。
## [param action]：按钮对应的动作，只用来取提示文字。
func _make_toggle_button(icon_name: StringName, action: Action) -> Button:
	var button := _make_button(icon_name, _action_tip(action))
	button.toggle_mode = true
	return button


## 建一个带图标和文字的按钮。
## [param icon_name]：图标名。
## [param text]：按钮文字。
## [param callback]：点击后调用的方法。
## [param tip]：鼠标悬停提示。
func _make_text_button(icon_name: StringName, text: String, callback: Callable, tip: String) -> Button:
	var button := _make_button(icon_name, tip)
	button.text = text
	button.add_theme_stylebox_override("normal", EditorTheme.flat_box(COLOR_BUTTON, 3, 8.0, 4.0))
	button.pressed.connect(callback)
	return button


## 建一个只有图标的按钮。
## [param icon_name]：图标名。
## [param tip]：鼠标悬停提示。
func _make_button(icon_name: StringName, tip: String) -> Button:
	var button := Button.new()
	button.icon = EditorIcons.get_icon(icon_name)
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(BUTTON_SIDE, BUTTON_SIDE)
	return button


## 建一个数字输入框。
## [param min_value]：最小值。
## [param max_value]：最大值。
## [param value]：初始值。
func _make_spin(min_value: float, max_value: float, value: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = min_value
	spin.max_value = max_value
	spin.step = 1.0
	spin.value = value
	spin.custom_minimum_size = Vector2(84.0, 0.0)
	var line_edit := spin.get_line_edit()
	line_edit.focus_mode = Control.FOCUS_CLICK
	line_edit.select_all_on_focus = true
	return spin


## 建一行文字。
## [param text]：文字内容。
## [param color]：文字颜色。
func _make_label(text: String, color: Color = COLOR_TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	return label


## 建一个面板小标题。
## [param text]：标题文字。
func _make_section_title(text: String) -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EditorTheme.flat_box(COLOR_PANEL_HEADER, 2, 8.0, 2.0))
	panel.add_child(_make_label(text, COLOR_TEXT_BRIGHT))
	return panel


## 建一条竖向分隔线。
func _make_v_line() -> ColorRect:
	var line := ColorRect.new()
	line.color = COLOR_LINE
	line.custom_minimum_size = Vector2(1.0, 0.0)
	line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return line


## 建一条横向分隔线。
func _make_h_line() -> ColorRect:
	var line := ColorRect.new()
	line.color = COLOR_LINE
	line.custom_minimum_size = Vector2(0.0, 1.0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line


## 建一条横栏，菜单栏、工具栏、状态栏和字符条面板都用它。
## [param top_border]：是否画上边框。
## [param bottom_border]：是否画下边框。
func _make_bar_panel(top_border: bool, bottom_border: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", EditorTheme.bar_box(top_border, bottom_border))
	return panel


## 建一个四周留边的容器。
## [param margin_h]：左右留边。
## [param margin_v]：上下留边。
func _make_margin(margin_h: int, margin_v: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", margin_h)
	margin.add_theme_constant_override("margin_right", margin_h)
	margin.add_theme_constant_override("margin_top", margin_v)
	margin.add_theme_constant_override("margin_bottom", margin_v)
	return margin


## 往菜单栏里加一个菜单。
## [param bar]：菜单栏。
## [param title]：菜单名。
func _add_menu(bar: MenuBar, title: String) -> PopupMenu:
	var popup := PopupMenu.new()
	popup.id_pressed.connect(_on_menu_selected)
	bar.add_child(popup)
	bar.set_menu_title(bar.get_menu_count() - 1, title)
	return popup


## 往菜单里加一项。
## [param popup]：菜单。
## [param action]：这一项执行的动作。
func _add_menu_item(popup: PopupMenu, action: Action) -> void:
	popup.add_item(_action_label(action), action)
	var shortcut := _make_action_shortcut(action)
	if shortcut != null:
		popup.set_item_shortcut(popup.item_count - 1, shortcut)


## 取动作的显示名。
## [param action]：动作。
func _action_label(action: Action) -> String:
	return ACTION_LABELS.get(action, "")


## 取动作的悬停提示，带快捷键。
## [param action]：动作。
func _action_tip(action: Action) -> String:
	var shortcut := _shortcut_text(action)
	if shortcut.is_empty():
		return _action_label(action)
	return "%s（%s）" % [_action_label(action), shortcut]


## 取动作的全部快捷键文字。
## [param action]：动作。
func _shortcut_text(action: Action) -> String:
	var parts: Array[String] = []
	for entry: Array in ACTION_KEYS:
		if entry[0] != action:
			continue
		var text := _make_shortcut(entry).get_as_text()
		if not parts.has(text):
			parts.append(text)
	return " / ".join(parts)


## 取动作的第一组快捷键文字，右侧对照表只列这一组，列才不会太宽。
## [param action]：动作。
func _primary_shortcut_text(action: Action) -> String:
	for entry: Array in ACTION_KEYS:
		if entry[0] == action:
			return _make_shortcut(entry).get_as_text()
	return ""


## 取动作的第一组快捷键，给菜单项显示用。
## [param action]：动作。
func _make_action_shortcut(action: Action) -> Shortcut:
	for entry: Array in ACTION_KEYS:
		if entry[0] == action:
			return _make_shortcut(entry)
	return null


## 按一组键位建快捷键资源。
## [param entry]：ACTION_KEYS 里的一项。
func _make_shortcut(entry: Array) -> Shortcut:
	var key := InputEventKey.new()
	key.keycode = entry[1]
	key.ctrl_pressed = entry[2]
	key.shift_pressed = entry[3]
	var shortcut := Shortcut.new()
	shortcut.events = [key]
	return shortcut


## 当前图集的列数。
func _cols() -> int:
	if _atlas == null or _atlas.is_empty() or _cell_size.x <= 0:
		return 0
	@warning_ignore("integer_division")
	return _atlas.get_width() / _cell_size.x


## 当前图集的行数。
func _rows() -> int:
	if _atlas == null or _atlas.is_empty() or _cell_size.y <= 0:
		return 0
	@warning_ignore("integer_division")
	return _atlas.get_height() / _cell_size.y


## 当前选中格的左上角纹素坐标。
func _cell_origin() -> Vector2i:
	return _cell_origin_at(_selected)


## 某一格左上角的纹素坐标。
## [param index]：格的编号，从 0 起。
func _cell_origin_at(index: int) -> Vector2i:
	var cols := maxi(_cols(), 1)
	@warning_ignore("integer_division")
	var row := index / cols
	return Vector2i((index % cols) * _cell_size.x, row * _cell_size.y)


## 读图集时记下它的底色和墨迹色。
## 底色取图里出现最多的颜色，墨迹取其余颜色里出现最多的那个；全图只有一种颜色时墨迹取和底色相反的颜色。
func _detect_colors() -> void:
	var counts := {}
	for y in _atlas.get_height():
		for x in _atlas.get_width():
			var key := _atlas.get_pixel(x, y).to_rgba32()
			counts[key] = counts.get(key, 0) + 1
	var empty_key := 0
	var empty_count := -1
	for key: int in counts:
		if counts[key] > empty_count:
			empty_key = key
			empty_count = counts[key]
	_empty_color = Color(empty_key)
	var ink_key := -1
	var ink_count := 0
	for key: int in counts:
		if key == empty_key or (key & 0xFF) <= 2:
			continue
		if counts[key] > ink_count:
			ink_key = key
			ink_count = counts[key]
	if ink_key >= 0:
		_ink_color = Color(ink_key)
	elif _empty_color.get_luminance() > 0.5:
		_ink_color = Color(0.0, 0.0, 0.0, 1.0)
	else:
		_ink_color = INK_COLOR


## 一个纹素算不算空格：全透明，或者等于图集底色。
## [param px]：要判断的纹素颜色。
func _is_blank(px: Color) -> bool:
	return px.a <= 0.01 or px.is_equal_approx(_empty_color)


## 颜色的中文说法，用在状态提示里。
## [param color]：要描述的颜色。
func _color_name(color: Color) -> String:
	if color.a <= 0.01:
		return "透明"
	if color.is_equal_approx(Color(0.0, 0.0, 0.0, 1.0)):
		return "黑"
	if color.is_equal_approx(Color(1.0, 1.0, 1.0, 1.0)):
		return "白"
	return "#%s" % color.to_html(false)


## 读入一张图集。
## [param path]：图集路径，留空则用输入框里的路径。
func _load_atlas(path: String) -> void:
	var target := path if not path.is_empty() else _path_edit.text.strip_edges()
	if target.is_empty():
		_set_status("请先填图集路径。")
		return
	if not FileAccess.file_exists(target):
		_set_status("找不到文件：%s" % target)
		return
	var img := Image.load_from_file(ProjectSettings.globalize_path(target))
	if img == null or img.is_empty():
		_set_status("读不出图集：%s" % target)
		return
	var format := img.get_format()
	_source_format = format if format in [Image.FORMAT_L8, Image.FORMAT_RGB8, Image.FORMAT_RGBA8] else Image.FORMAT_RGBA8
	if format != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if _atlas != null and not _atlas.is_empty():
		_push_undo()
	_atlas = img
	_atlas_path = target
	_set_path(target)
	_selected = 0
	_guess_cell_size()
	_detect_colors()
	_width_spin.set_value_no_signal(_cell_size.x)
	_height_spin.set_value_no_signal(_cell_size.y)
	_refresh()
	_set_status("已载入 %s（%d×%d，单格 %d×%d，共 %d 格）。底色%s、墨迹%s，保存时沿用。" % [
		target, _atlas.get_width(), _atlas.get_height(),
		_cell_size.x, _cell_size.y, _cols() * _rows(), _color_name(_empty_color), _color_name(_ink_color)])


## 按图集尺寸猜一个单格尺寸。
## 只覆盖项目里现有的三种图集（8×8 与 8×16），猜不中时保持当前设置让用户自己改。
func _guess_cell_size() -> void:
	var w := _atlas.get_width()
	var h := _atlas.get_height()
	if (h == 8 or h == 16) and w % 8 == 0:
		_cell_size = Vector2i(8, h)
		return
	_set_status("图集尺寸 %d×%d 认不出单格大小，请手动填「格宽」「格高」。" % [w, h])


## 新建一张只有一格的空白图集，单格尺寸沿用当前设置。
func _new_blank_atlas() -> void:
	_create_blank_atlas(_cell_size)


## 新建一张只有一格的空白图集并选中它。
## [param cell_size]：新字符格的宽高，单位是纹素。
func _create_blank_atlas(cell_size: Vector2i) -> void:
	_cell_size = Vector2i(clampi(cell_size.x, 1, int(MAX_CELL_SIDE)), clampi(cell_size.y, 1, int(MAX_CELL_SIDE)))
	var img := Image.create(_cell_size.x, _cell_size.y, false, Image.FORMAT_RGBA8)
	img.fill(_empty_color)
	_atlas = img
	_atlas_path = ""
	_set_path("")
	_selected = 0
	_width_spin.set_value_no_signal(_cell_size.x)
	_height_spin.set_value_no_signal(_cell_size.y)
	_refresh()


## 弹出新建空白字符格的提示框。
func _open_new_dialog() -> void:
	_new_width_spin.set_value_no_signal(_cell_size.x)
	_new_height_spin.set_value_no_signal(_cell_size.y)
	_new_dialog.popup_centered()


## 切换画笔。
## [param tool]：要切到的画笔。
func _set_tool(tool: Tool) -> void:
	_tool = tool
	_pencil_button.set_pressed_no_signal(tool == Tool.PENCIL)
	_eraser_button.set_pressed_no_signal(tool == Tool.ERASER)
	_canvas.ink = tool == Tool.PENCIL


## 把整张图集和选中格同步到界面。
func _refresh() -> void:
	var total := _cols() * _rows()
	_selected = clampi(_selected, 0, maxi(total - 1, 0))
	_canvas.atlas = _atlas
	_canvas.cell_size = _cell_size
	_canvas.cell_origin = _cell_origin()
	_canvas.zoom = _zoom
	_canvas.ink_color = _ink_color
	_canvas.empty_color = _empty_color
	_canvas.custom_minimum_size = Vector2(_cell_size) * _zoom + Vector2(PixelCanvas.BORDER, PixelCanvas.BORDER) * 2.0
	_canvas.queue_redraw()
	_strip.atlas = _atlas
	_strip.cell_size = _cell_size
	_strip.selected = _selected
	_strip.empty_color = _empty_color
	_strip.queue_redraw()
	_swatches.ink_color = _ink_color
	_swatches.empty_color = _empty_color
	_swatches.queue_redraw()
	_refresh_info()


## 把图集信息、选中格和按钮可用状态同步到界面。
func _refresh_info() -> void:
	var total := _cols() * _rows()
	_atlas_info.text = "单格 %d×%d · %d 列 × %d 行 · 共 %d 格" % [
		_cell_size.x, _cell_size.y, _cols(), _rows(), total]
	_cell_info.text = "第 %d 格 / 共 %d 格" % [_selected, total]
	_doc_tab.text = _atlas_path.get_file() if not _atlas_path.is_empty() else "未命名"
	_doc_tab.tooltip_text = _atlas_path
	_zoom_info.text = "放大 ×%d" % int(_zoom)
	_undo_button.disabled = _undo_stack.is_empty()
	_redo_button.disabled = _redo_stack.is_empty()
	_paste_button.disabled = _clipboard == null


## 记一步撤销。
func _push_undo() -> void:
	_undo_stack.append(_make_snapshot())
	if _undo_stack.size() > MAX_UNDO:
		_undo_stack.pop_front()
	_redo_stack.clear()
	_refresh_info()


## 把当前图集、单格尺寸、选中格和路径打包成一份快照。
func _make_snapshot() -> Dictionary:
	var snapshot := Image.new()
	if _atlas != null and not _atlas.is_empty():
		snapshot.copy_from(_atlas)
	return {
		"atlas": snapshot,
		"cell_size": _cell_size,
		"selected": _selected,
		"path": _atlas_path,
		"source_format": _source_format,
		"empty_color": _empty_color,
		"ink_color": _ink_color,
	}


## 把一份快照恢复成当前状态。
## [param snapshot]：_make_snapshot 存下来的快照。
func _restore(snapshot: Dictionary) -> void:
	var restored := Image.new()
	restored.copy_from(snapshot["atlas"])
	_atlas = restored
	_cell_size = snapshot["cell_size"]
	_selected = snapshot["selected"]
	_atlas_path = snapshot["path"]
	_source_format = snapshot["source_format"]
	_empty_color = snapshot["empty_color"]
	_ink_color = snapshot["ink_color"]
	_set_path(_atlas_path)
	_width_spin.set_value_no_signal(_cell_size.x)
	_height_spin.set_value_no_signal(_cell_size.y)
	_refresh()


## 撤销上一步。
func _undo() -> void:
	if _undo_stack.is_empty():
		_set_status("没有可撤销的操作。")
		return
	_redo_stack.append(_make_snapshot())
	_restore(_undo_stack.pop_back())
	_set_status("已撤销。")


## 重做刚撤销的一步。
func _redo() -> void:
	if _redo_stack.is_empty():
		_set_status("没有可重做的操作。")
		return
	_undo_stack.append(_make_snapshot())
	_restore(_redo_stack.pop_back())
	_set_status("已重做。")


## 把当前格填成空格。
func _clear_cell() -> void:
	if _atlas == null or _atlas.is_empty():
		return
	_push_undo()
	var origin := _cell_origin()
	_atlas.fill_rect(Rect2i(origin, _cell_size), _empty_color)
	_refresh()
	_set_status("已清空第 %d 格。" % _selected)


## 删除当前格。
## 空白格直接删；画了内容的格先弹提示框，确认后才删。
func _delete_cell() -> void:
	if _atlas == null or _atlas.is_empty():
		return
	if _cols() * _rows() <= 1:
		_set_status("只剩一格了，删掉就没有图集了。")
		return
	if _cell_has_content(_selected):
		_delete_message.text = "第 %d 格不是空白格，里面已经画了内容。\n删除后，它后面的各格会依次前移一位。\n\n确定删除吗？" % _selected
		_delete_dialog.popup_centered()
		return
	_remove_cell(_selected)


## 某一格里是否画了内容。
## [param index]：格的编号，从 0 起。
func _cell_has_content(index: int) -> bool:
	var origin := _cell_origin_at(index)
	for y in _cell_size.y:
		for x in _cell_size.x:
			var px := _atlas.get_pixel(origin.x + x, origin.y + y)
			if not _is_blank(px):
				return true
	return false


## 把某一格从图集里拿掉，后面的各格依次前移一格。
## 单行图集会缩窄一格；多行图集列数不变，末尾空出来的格子补成空白。
## [param index]：要拿掉的格的编号，从 0 起。
func _remove_cell(index: int) -> void:
	var cols := _cols()
	var rows := _rows()
	var total := cols * rows
	if total <= 1 or index < 0 or index >= total:
		return
	_push_undo()
	var left := total - 1
	var single_row := rows <= 1
	var new_cols := left if single_row else cols
	@warning_ignore("integer_division")
	var new_rows := 1 if single_row else (left + cols - 1) / cols
	var shrunk := Image.create(new_cols * _cell_size.x, new_rows * _cell_size.y, false, Image.FORMAT_RGBA8)
	shrunk.fill(_empty_color)
	for slot in range(total):
		if slot == index:
			continue
		var target := slot if slot < index else slot - 1
		shrunk.blit_rect(_atlas, Rect2i(_cell_origin_at(slot), _cell_size), _cell_origin_at(target))
	_atlas = shrunk
	_selected = mini(index, left - 1)
	_refresh()
	var tail := "末尾空出一格空白。" if not single_row and cols > 1 else ""
	_set_status("已删除第 %d 格，后面各格依次前移，现在共 %d 格。%s按 Ctrl+Z 可以撤销。" % [index, left, tail])


## 把某一格挪到另一个位置，中间各格依次让位。
## 图集尺寸不变，只换各格内容的先后；挪完选中落点那一格。
## [param from]：被拖动的格的编号，从 0 起。
## [param to]：要挪到的格的编号，从 0 起。
func _move_cell(from: int, to: int) -> void:
	if _atlas == null or _atlas.is_empty():
		return
	var total := _cols() * _rows()
	if from < 0 or to < 0 or from >= total or to >= total or from == to:
		return
	_push_undo()
	var order: Array[int] = []
	for slot in total:
		if slot != from:
			order.append(slot)
	order.insert(to, from)
	var moved := Image.new()
	moved.copy_from(_atlas)
	for slot in total:
		moved.blit_rect(_atlas, Rect2i(_cell_origin_at(order[slot]), _cell_size), _cell_origin_at(slot))
	_atlas = moved
	_selected = to
	_refresh()
	_set_status("已把第 %d 格挪到第 %d 格，中间各格依次让位。按 Ctrl+Z 可以撤销。" % [from, to])


## 把当前格复制进剪贴板。
func _copy_cell() -> void:
	if _atlas == null or _atlas.is_empty():
		return
	_clipboard = Image.create(_cell_size.x, _cell_size.y, false, Image.FORMAT_RGBA8)
	_clipboard.blit_rect(_atlas, Rect2i(_cell_origin(), _cell_size), Vector2i.ZERO)
	_refresh_info()
	_set_status("已复制第 %d 格（%d×%d）。" % [_selected, _cell_size.x, _cell_size.y])


## 把当前格复制进剪贴板再清空。
func _cut_cell() -> void:
	if _atlas == null or _atlas.is_empty():
		return
	_copy_cell()
	_clear_cell()
	_set_status("已剪切第 %d 格。" % _selected)


## 把剪贴板里的字符格写进当前格。
func _paste_cell() -> void:
	if _atlas == null or _atlas.is_empty():
		return
	if _clipboard == null:
		_set_status("剪贴板是空的，先复制一格。")
		return
	if _clipboard.get_size() != _cell_size:
		_set_status("剪贴板是 %d×%d，当前格是 %d×%d，尺寸不一样没法粘贴。" % [
			_clipboard.get_width(), _clipboard.get_height(), _cell_size.x, _cell_size.y])
		return
	_push_undo()
	_atlas.blit_rect(_clipboard, Rect2i(Vector2i.ZERO, _cell_size), _cell_origin())
	_refresh()
	_set_status("已粘贴到第 %d 格。" % _selected)


## 在图集末尾追加空白字符并选中它。
## 单行图集会横向扩宽一格；多行图集会另起一整行，保持网格仍是矩形。
func _append_cell() -> void:
	if _atlas == null or _atlas.is_empty():
		_new_blank_atlas()
		_set_status("已新建一格空白图集。")
		return
	_push_undo()
	var cols := _cols()
	var rows := _rows()
	var new_index := cols * rows
	var old_w := _atlas.get_width()
	var old_h := _atlas.get_height()
	var single_row := rows <= 1
	var grown := Image.new()
	if single_row:
		grown = Image.create(old_w + _cell_size.x, old_h, false, Image.FORMAT_RGBA8)
	else:
		grown = Image.create(old_w, old_h + _cell_size.y, false, Image.FORMAT_RGBA8)
	grown.fill(_empty_color)
	grown.blit_rect(_atlas, Rect2i(0, 0, old_w, old_h), Vector2i.ZERO)
	_atlas = grown
	_selected = new_index
	_refresh()
	if single_row:
		_set_status("已追加第 %d 格（现在共 %d 格），画完记得保存。" % [new_index, _cols() * _rows()])
	else:
		_set_status("已另起一行，新增 %d 格空白（现在共 %d 格），当前选中第 %d 格。" % [
			cols, _cols() * _rows(), new_index])


## 覆盖保存到当前图集路径。
func _save_overwrite() -> void:
	if _atlas == null or _atlas.is_empty():
		_set_status("没有可保存的图集。")
		return
	if _atlas_path.is_empty():
		_set_status("这张图集还没有路径，请用「另存为」。")
		_save_dialog.popup()
		return
	_write_atlas(_atlas_path)


## 另存到指定路径。
## [param path]：目标路径。
func _save_as(path: String) -> void:
	if _atlas == null or _atlas.is_empty():
		_set_status("没有可保存的图集。")
		return
	if not path.ends_with(".png"):
		path += ".png"
	_write_atlas(path)


## 把当前图集写进磁盘并修好导入设置。
## [param path]：目标路径。
func _write_atlas(path: String) -> void:
	var out := _prepare_export()
	var err := out.save_png(path)
	if err != OK:
		_set_status("保存失败（错误码 %d）：%s" % [err, path])
		return
	_atlas_path = path
	_set_path(path)
	var note := _ensure_lossless_import(path)
	_refresh()
	_set_status("已保存 %s。%s" % [path, note])


## 准备要写进磁盘的图。
## 底色不透明时把残留的全透明纹素改成底色，背景才统一；没有透明纹素时按原图的格式输出。
func _prepare_export() -> Image:
	var out := _atlas
	var opaque := _empty_color.a > 0.01
	var transparent := 0
	for y in _atlas.get_height():
		for x in _atlas.get_width():
			if _atlas.get_pixel(x, y).a > 0.01:
				continue
			if opaque:
				_atlas.set_pixel(x, y, _empty_color)
			else:
				transparent += 1
	if transparent == 0 and _source_format != Image.FORMAT_RGBA8:
		out = _atlas.duplicate() as Image
		out.convert(_source_format)
	return out


## 保证图集的导入设置是无损加关闭 mipmap。
## 只改 `compress/mode` 与 `mipmaps/generate` 两行，其余设置原样保留。
## [param path]：图集路径。
func _ensure_lossless_import(path: String) -> String:
	var import_path := path + ".import"
	if not FileAccess.file_exists(import_path):
		return "还没有 .import，编辑器首次导入时会用默认的无损加关 mipmap。"
	var text := FileAccess.get_file_as_string(import_path)
	var lines := text.split("\n")
	var changed: Array[String] = []
	for i in lines.size():
		var line := lines[i]
		if line.begins_with("compress/mode=") and line != "compress/mode=0":
			lines[i] = "compress/mode=0"
			changed.append("compress/mode 改成 0（无损）")
		elif line.begins_with("mipmaps/generate=") and line != "mipmaps/generate=false":
			lines[i] = "mipmaps/generate=false"
			changed.append("mipmaps/generate 改成 false")
	if changed.is_empty():
		return "导入设置已经是无损加关 mipmap。"
	var file := FileAccess.open(import_path, FileAccess.WRITE)
	if file == null:
		return "但改不了 %s，请手动把 compress/mode 设成 0、mipmaps/generate 关掉。" % import_path
	file.store_string("\n".join(lines))
	file.close()
	return "已修正导入设置：%s。切回编辑器会自动重新导入。" % "、".join(changed)


## 显示一行状态提示。
## [param text]：要显示的文字。
func _set_status(text: String) -> void:
	_status.text = text


## 把路径填进输入框，并让光标停在末尾，这样长路径也看得见文件名。
## [param path]：图集路径。
func _set_path(path: String) -> void:
	_path_edit.text = path
	_path_edit.caret_column = path.length()


## 改缩放。
## [param value]：新的放大倍数。
func _set_zoom(value: float) -> void:
	_zoom = clampf(value, MIN_ZOOM, MAX_ZOOM)
	_zoom_spin.set_value_no_signal(_zoom)
	_canvas.zoom = _zoom
	_canvas.custom_minimum_size = Vector2(_cell_size) * _zoom + Vector2(PixelCanvas.BORDER, PixelCanvas.BORDER) * 2.0
	_canvas.queue_redraw()
	_zoom_info.text = "放大 ×%d" % int(_zoom)


## 缩放到刚好让当前格放进画布区。
func _zoom_to_fit() -> void:
	var view := _canvas_scroll.size
	if _cell_size.x <= 0 or _cell_size.y <= 0 or view.x <= 0.0 or view.y <= 0.0:
		return
	var fit := floorf(minf((view.x - FIT_MARGIN) / _cell_size.x, (view.y - FIT_MARGIN) / _cell_size.y))
	_set_zoom(fit)
	_set_status("已缩放到适应窗口（放大 ×%d）。" % int(_zoom))


## 开关网格。
func _toggle_grid() -> void:
	_grid_button.set_pressed_no_signal(not _grid_button.button_pressed)
	_on_grid_toggled(_grid_button.button_pressed)


## 选中偏移若干格。
## [param delta]：往前往后偏几格。
func _select_offset(delta: int) -> void:
	var total := _cols() * _rows()
	if total <= 0 or delta == 0:
		return
	_select_cell(clampi(_selected + delta, 0, total - 1))


## 选中指定格。
## [param index]：格的编号，从 0 起。
func _select_cell(index: int) -> void:
	_selected = index
	_refresh()
	_set_status("已选中第 %d 格。" % index)


func _on_menu_selected(id: int) -> void:
	_do_action(id as Action)


func _on_cell_selected(index: int) -> void:
	_select_cell(index)


func _on_cell_dropped(from: int, to: int) -> void:
	_move_cell(from, to)


func _on_canvas_edited() -> void:
	_strip.queue_redraw()


func _on_canvas_hovered(pixel: Vector2i) -> void:
	if pixel.x < 0:
		_cursor_info.text = "X -  Y -"
	else:
		_cursor_info.text = "X %d  Y %d" % [pixel.x, pixel.y]


func _on_new_cell_confirmed() -> void:
	var cell_size := Vector2i(int(_new_width_spin.value), int(_new_height_spin.value))
	_push_undo()
	_create_blank_atlas(cell_size)
	_set_status("已新建空白字符格（单格 %d×%d）。画完用「另存为」存成 PNG，按 Ctrl+Z 可以撤销。" % [
		_cell_size.x, _cell_size.y])


func _on_delete_confirmed() -> void:
	if _atlas == null or _atlas.is_empty():
		return
	_remove_cell(_selected)


func _on_cell_size_changed(_value: float) -> void:
	_cell_size = Vector2i(int(_width_spin.value), int(_height_spin.value))
	_refresh()
	_set_status("单格尺寸改成 %d×%d，现在共 %d 格。" % [_cell_size.x, _cell_size.y, _cols() * _rows()])


func _on_zoom_changed(value: float) -> void:
	_set_zoom(value)


func _on_grid_toggled(on: bool) -> void:
	_canvas.show_grid = on
	_canvas.queue_redraw()


class PixelCanvas extends Control:
	## 单个字符格的绘制区。
	## 
	## 直接改写图集里的像素，画之前发 `stroke_began` 让外面记撤销。

	signal stroke_began
	signal edited
	signal hovered(pixel: Vector2i)

	## 画布四周留给边框的宽度。
	const BORDER := 1.0

	var atlas: Image
	var cell_origin: Vector2i = Vector2i.ZERO
	var cell_size: Vector2i = Vector2i(8, 8)
	var zoom: float = 24.0
	var ink: bool = true
	var ink_color: Color = INK_COLOR
	var empty_color: Color = EMPTY_COLOR
	var show_grid: bool = true

	var _painting: bool = false
	var _last: Vector2i = Vector2i(-1, -1)
	var _hover: Vector2i = Vector2i(-1, -1)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true

	func _draw() -> void:
		var cell_px := Vector2(cell_size) * zoom
		var area := Rect2(Vector2(BORDER, BORDER), cell_px)
		draw_rect(area, Color(0.0, 0.0, 0.0))
		if atlas == null or atlas.is_empty() or cell_size.x <= 0 or cell_size.y <= 0:
			return
		for y in cell_size.y:
			for x in cell_size.x:
				var px := atlas.get_pixel(cell_origin.x + x, cell_origin.y + y)
				if px.a > 0.01 and not px.is_equal_approx(empty_color):
					draw_rect(Rect2(area.position + Vector2(x, y) * zoom, Vector2(zoom, zoom)), Color(1.0, 1.0, 1.0))
		if show_grid and zoom >= 6.0:
			var line_color := Color(1.0, 1.0, 1.0, 0.13)
			for x in cell_size.x + 1:
				var top := area.position + Vector2(x * zoom + 0.5, 0.0)
				draw_line(top, top + Vector2(0.0, cell_px.y), line_color, 1.0)
			for y in cell_size.y + 1:
				var left := area.position + Vector2(0.0, y * zoom + 0.5)
				draw_line(left, left + Vector2(cell_px.x, 0.0), line_color, 1.0)
		if _hover.x >= 0:
			var hover_rect := Rect2(area.position + Vector2(_hover) * zoom + Vector2(0.5, 0.5), Vector2(zoom - 1.0, zoom - 1.0))
			draw_rect(hover_rect, Color(0.35, 0.7, 1.0, 0.9), false, 1.0)
		draw_rect(area.grow(0.5), Color(1.0, 1.0, 1.0, 0.4), false, 1.0)

	func _gui_input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button != null and button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				var target := _pixel_at(button.position)
				if not _inside(target):
					return
				_painting = true
				_last = Vector2i(-1, -1)
				stroke_began.emit()
				_paint_to(target)
			else:
				_painting = false
			accept_event()
			return
		var motion := event as InputEventMouseMotion
		if motion != null:
			_set_hover(_pixel_at(motion.position))
			if _painting:
				_paint_to(_pixel_at(motion.position))
				accept_event()

	## 屏幕坐标换算成格内纹素坐标。
	func _pixel_at(pos: Vector2) -> Vector2i:
		var local := (pos - Vector2(BORDER, BORDER)) / zoom
		return Vector2i(floori(local.x), floori(local.y))

	## 纹素坐标是否落在格内。
	func _inside(pixel: Vector2i) -> bool:
		return pixel.x >= 0 and pixel.y >= 0 and pixel.x < cell_size.x and pixel.y < cell_size.y

	## 更新鼠标悬停的纹素。
	func _set_hover(pixel: Vector2i) -> void:
		var next := pixel if _inside(pixel) else Vector2i(-1, -1)
		if next == _hover:
			return
		_hover = next
		hovered.emit(next)
		queue_redraw()

	## 从上一笔的落点连到这一笔的落点，避免拖快了出现断点。
	func _paint_to(target: Vector2i) -> void:
		if atlas == null or atlas.is_empty():
			return
		var start := _last if _last.x >= 0 else target
		var steps := maxi(absi(target.x - start.x), absi(target.y - start.y))
		for i in steps + 1:
			var t := float(i) / float(steps) if steps > 0 else 0.0
			var p := Vector2i(roundi(lerpf(start.x, target.x, t)), roundi(lerpf(start.y, target.y, t)))
			_set_pixel(p)
		_last = target
		edited.emit()
		queue_redraw()

	## 写入一个纹素。
	func _set_pixel(p: Vector2i) -> void:
		if not _inside(p):
			return
		var color := ink_color if ink else empty_color
		atlas.set_pixel(cell_origin.x + p.x, cell_origin.y + p.y, color)


class CellStrip extends Control:
	## 整张图集的缩略条，点一下选中某一格，按住拖到另一格上可以调换字符顺序。

	signal cell_selected(index: int)
	## 把某一格拖到另一格上松开时发出。
	signal cell_dropped(from: int, to: int)

	## 缩略条四周留的余量。
	const PADDING := 8.0
	## 按住移动超过这么多像素才算拖动，否则算点击。
	const DRAG_THRESHOLD := 4.0

	var atlas: Image
	var cell_size: Vector2i = Vector2i(8, 8)
	var selected: int = 0
	var empty_color: Color = EMPTY_COLOR

	var _scale: float = 1.0
	var _hover: int = -1
	var _drag_from: int = -1
	var _drag_to: int = -1
	var _dragging: bool = false
	var _press_pos: Vector2 = Vector2.ZERO
	var _drag_pos: Vector2 = Vector2.ZERO

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), COLOR_WORKSPACE)
		if atlas == null or atlas.is_empty() or cell_size.x <= 0 or cell_size.y <= 0:
			return
		var w := float(atlas.get_width())
		var h := float(atlas.get_height())
		var fit := minf((size.x - PADDING * 2.0) / w, (size.y - PADDING * 2.0) / h)
		# 放大倍数取整数，像素块才整齐；只有一格都放不下时才用小数
		_scale = floorf(fit) if fit >= 1.0 else fit
		var origin := _origin()
		draw_rect(Rect2(origin, Vector2(w, h) * _scale), Color(0.0, 0.0, 0.0))
		@warning_ignore("integer_division")
		var cols := maxi(int(w) / cell_size.x, 1)
		@warning_ignore("integer_division")
		var rows := maxi(int(h) / cell_size.y, 1)
		for row in rows:
			for col in cols:
				var cell_pos := origin + Vector2(col * cell_size.x, row * cell_size.y) * _scale
				for y in cell_size.y:
					for x in cell_size.x:
						var px := atlas.get_pixel(col * cell_size.x + x, row * cell_size.y + y)
						if px.a > 0.01 and not px.is_equal_approx(empty_color):
							draw_rect(Rect2(cell_pos + Vector2(x, y) * _scale, Vector2(_scale, _scale)),
									Color(1.0, 1.0, 1.0))
				draw_rect(Rect2(cell_pos, Vector2(cell_size) * _scale), Color(1.0, 1.0, 1.0, 0.22), false, 1.0)
		if _hover >= 0 and _hover != selected:
			draw_rect(_cell_rect(_hover), Color(1.0, 1.0, 1.0, 0.55), false, 1.0)
		draw_rect(_cell_rect(selected), COLOR_ACCENT, false, 2.0)
		if _dragging:
			_draw_drag()

	## 拖动时画落点高亮和跟着鼠标走的那一格。
	func _draw_drag() -> void:
		if _drag_from < 0:
			return
		if _drag_to >= 0 and _drag_to != _drag_from:
			var target := _cell_rect(_drag_to)
			draw_rect(target, Color(COLOR_ACCENT, 0.35))
			draw_rect(target, COLOR_ACCENT_HOVER, false, 2.0)
		var cell_px := Vector2(cell_size) * _scale
		var top_left := _drag_pos - cell_px * 0.5
		draw_rect(Rect2(top_left, cell_px), Color(0.0, 0.0, 0.0, 0.85))
		@warning_ignore("integer_division")
		var cols := maxi(atlas.get_width() / cell_size.x, 1)
		@warning_ignore("integer_division")
		var origin := Vector2i((_drag_from % cols) * cell_size.x, (_drag_from / cols) * cell_size.y)
		for y in cell_size.y:
			for x in cell_size.x:
				var px := atlas.get_pixel(origin.x + x, origin.y + y)
				if px.a > 0.01 and not px.is_equal_approx(empty_color):
					draw_rect(Rect2(top_left + Vector2(x, y) * _scale, Vector2(_scale, _scale)), Color(1.0, 1.0, 1.0, 0.9))
		draw_rect(Rect2(top_left, cell_px), COLOR_ACCENT_HOVER, false, 1.0)

	func _gui_input(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			if _drag_from >= 0:
				_update_drag(motion.position)
			else:
				_set_hover(_cell_at(motion.position))
			return
		var click := event as InputEventMouseButton
		if click == null or click.button_index != MOUSE_BUTTON_LEFT:
			return
		if click.pressed:
			var index := _cell_at(click.position)
			if index < 0:
				return
			_press_pos = click.position
			_drag_pos = click.position
			_drag_from = index
			_drag_to = -1
			_dragging = false
			cell_selected.emit(index)
			accept_event()
			return
		_finish_drag(click.position)
		accept_event()

	## 按住移动时更新拖动状态：超过阈值才算拖动，并记下鼠标下面的落点格。
	## [param pos]：鼠标在控件里的位置。
	func _update_drag(pos: Vector2) -> void:
		_drag_pos = pos
		if not _dragging and pos.distance_to(_press_pos) >= DRAG_THRESHOLD:
			_dragging = true
		_drag_to = _cell_at(pos) if _dragging else -1
		queue_redraw()

	## 松开左键：真的拖动过并落在别的格上才发 `cell_dropped`，否则只是一次点击。
	## [param pos]：鼠标在控件里的位置。
	func _finish_drag(pos: Vector2) -> void:
		if _dragging and _drag_from >= 0:
			var to := _cell_at(pos)
			if to >= 0 and to != _drag_from:
				cell_dropped.emit(_drag_from, to)
		_drag_from = -1
		_drag_to = -1
		_dragging = false
		_set_hover(_cell_at(pos))
		queue_redraw()

	## 缩略图左上角在控件里的位置。
	func _origin() -> Vector2:
		var w := float(atlas.get_width())
		var h := float(atlas.get_height())
		return Vector2((size.x - w * _scale) * 0.5, (size.y - h * _scale) * 0.5)

	## 某一格在控件里的矩形。
	func _cell_rect(index: int) -> Rect2:
		@warning_ignore("integer_division")
		var cols := maxi(atlas.get_width() / cell_size.x, 1)
		var cell_pos := _origin() + Vector2((index % cols) * cell_size.x, (index / cols) * cell_size.y) * _scale
		return Rect2(cell_pos, Vector2(cell_size) * _scale)

	## 屏幕坐标换算成格的编号，点在图集外面时返回 -1。
	func _cell_at(pos: Vector2) -> int:
		if atlas == null or atlas.is_empty() or _scale <= 0.0:
			return -1
		var local := (pos - _origin()) / _scale
		@warning_ignore("integer_division")
		var cols := maxi(atlas.get_width() / cell_size.x, 1)
		@warning_ignore("integer_division")
		var rows := maxi(atlas.get_height() / cell_size.y, 1)
		var col := floori(local.x / cell_size.x)
		var row := floori(local.y / cell_size.y)
		if col < 0 or row < 0 or col >= cols or row >= rows:
			return -1
		return row * cols + col

	## 更新鼠标悬停的格。
	func _set_hover(index: int) -> void:
		if index == _hover:
			return
		_hover = index
		queue_redraw()


class SwatchPair extends Control:
	## 画笔栏底部的两个色块，左上是墨迹色，右下是空格色。
	## 
	## 空格色透明时画成棋盘。点墨迹色块切到铅笔，点空格色块切到橡皮。

	signal ink_picked
	signal empty_picked

	## 单个色块的边长。
	const SIDE := 26.0
	## 棋盘格边长。
	const CHECK := 6.5

	var ink_color: Color = INK_COLOR
	var empty_color: Color = EMPTY_COLOR

	func _init() -> void:
		custom_minimum_size = Vector2(SIDE + 8.0, SIDE + 8.0)
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = "左上是墨迹色，右下是空格色（透明时画成棋盘）。点色块可以切换铅笔和橡皮。"

	func _draw() -> void:
		var back := Rect2(Vector2(8.0, 8.0), Vector2(SIDE, SIDE))
		if empty_color.a > 0.01:
			draw_rect(back, empty_color)
		else:
			draw_rect(back, Color(0.55, 0.55, 0.55))
			var count := ceili(SIDE / CHECK)
			for y in count:
				for x in count:
					if (x + y) % 2 == 0:
						draw_rect(Rect2(back.position + Vector2(x, y) * CHECK, Vector2(CHECK, CHECK)), Color(0.82, 0.82, 0.82))
		draw_rect(back.grow(0.5), _frame_color(empty_color), false, 1.0)
		var front := Rect2(Vector2.ZERO, Vector2(SIDE, SIDE))
		draw_rect(front, ink_color)
		draw_rect(front.grow(0.5), _frame_color(ink_color), false, 1.0)

	## 色块描边：底色太暗时用浅色描，深色面板上才看得见。
	## [param fill]：色块里填的颜色。
	func _frame_color(fill: Color) -> Color:
		if fill.a > 0.01 and fill.get_luminance() < 0.2:
			return Color(0.6, 0.6, 0.6, 0.9)
		return Color(0.0, 0.0, 0.0, 0.9)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click == null or click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
			return
		if click.position.x < SIDE and click.position.y < SIDE:
			ink_picked.emit()
		else:
			empty_picked.emit()
		accept_event()


class EditorIcons:
	## 编辑器用的单色线条图标。
	## 
	## 图标用 SVG 字符串写在代码里，启动时用 [method Image.load_svg_from_string] 画成贴图，不依赖任何图片文件。[br]
	## 线条一律白色，由按钮主题里的图标颜色上色。

	## 图标的设计尺寸。
	const SIZE := 24
	## 画贴图时的倍数，高分屏上不糊。
	const RENDER_SCALE := 2.0
	## 线条样式。
	const STROKE := 'fill="none" stroke="#ffffff" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"'

	## 图标名到 SVG 元素的对应表。
	const SHAPES := {
		&"new": '<path d="M6 3h8l4 4v14H6z"/><path d="M14 3v4h4"/><path d="M12 11v6"/><path d="M9 14h6"/>',
		&"open": '<path d="M3 6h6l2 2h10v11H3z"/>',
		&"save": '<path d="M5 3h11l3 3v15H5z"/><path d="M8 3v5h7V3"/><path d="M8 21v-7h8v7"/>',
		&"save_as": '<path d="M5 3h11l3 3v7"/><path d="M12 21H5V3"/><path d="M8 3v5h7V3"/><path d="M17 15v6"/><path d="M14 18h6"/>',
		&"load": '<path d="M20 12a8 8 0 1 1-2.34-5.66"/><path d="M17.66 1.34v5h5"/>',
		&"undo": '<path d="M9 5L4 10l5 5"/><path d="M4 10h10a6 6 0 0 1 0 12h-3"/>',
		&"redo": '<path d="M15 5l5 5-5 5"/><path d="M20 10H10a6 6 0 0 0 0 12h3"/>',
		&"cut": '<circle cx="6" cy="7" r="3"/><circle cx="6" cy="17" r="3"/><path d="M8.2 8.8L20 18"/><path d="M8.2 15.2L20 6"/>',
		&"copy": '<path d="M9 9h11v11H9z"/><path d="M15 9V4H4v11h5"/>',
		&"paste": '<path d="M9 4h6v3H9z"/><path d="M9 5H5v16h14V5h-4"/>',
		&"clear": '<path d="M4 7h16"/><path d="M9 7V4h6v3"/><path d="M6 7l1 13h10l1-13"/><path d="M10 11v5"/><path d="M14 11v5"/>',
		&"append": '<path d="M4 4h16v16H4z"/><path d="M12 8v8"/><path d="M8 12h8"/>',
		&"delete": '<path d="M4 4h16v16H4z"/><path d="M8 12h8"/>',
		&"pencil": '<path d="M4 20l1-4L16 5l3 3L8 19z"/><path d="M14 7l3 3"/>',
		&"eraser": '<path d="M4 16l9-10 6 5-8 9H8z"/><path d="M9 11l6 5"/><path d="M13 20h7"/>',
		&"grid": '<path d="M4 4h16v16H4z"/><path d="M4 9.3h16"/><path d="M4 14.7h16"/><path d="M9.3 4v16"/><path d="M14.7 4v16"/>',
		&"zoom_in": '<circle cx="10.5" cy="10.5" r="6"/><path d="M15 15l5 5"/><path d="M10.5 7.5v6"/><path d="M7.5 10.5h6"/>',
		&"zoom_out": '<circle cx="10.5" cy="10.5" r="6"/><path d="M15 15l5 5"/><path d="M7.5 10.5h6"/>',
		&"fit": '<path d="M4 9V4h5"/><path d="M15 4h5v5"/><path d="M20 15v5h-5"/><path d="M9 20H4v-5"/>',
		&"prev": '<path d="M15 5l-7 7 7 7"/>',
		&"next": '<path d="M9 5l7 7-7 7"/>',
	}

	static var _cache: Dictionary = {}

	## 取一个图标的贴图。
	## [param icon_name]：图标名。
	static func get_icon(icon_name: StringName) -> Texture2D:
		if _cache.has(icon_name):
			return _cache[icon_name]
		if not SHAPES.has(icon_name):
			push_error("没有这个图标：%s" % icon_name)
			return null
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><g %s>%s</g></svg>' % [
			SIZE, SIZE, SIZE, SIZE, STROKE, SHAPES[icon_name]]
		var img := Image.new()
		var err := img.load_svg_from_string(svg, RENDER_SCALE)
		if err != OK:
			push_error("图标画不出来：%s（错误码 %d）" % [icon_name, err])
			return null
		var texture := ImageTexture.create_from_image(img)
		_cache[icon_name] = texture
		return texture


class EditorTheme:
	## 编辑器界面的主题。
	## 
	## 以引擎默认主题为底再覆盖关键项，项目主题里给游戏用的按钮和输入框样式就不会漏进来。[br]
	## 字体沿用项目主题的默认字体，项目没设主题时退回引擎默认字体。

	## 建一份主题。
	static func build() -> Theme:
		var theme := ThemeDB.get_default_theme().duplicate() as Theme
		var project_theme := ThemeDB.get_project_theme()
		if project_theme != null and project_theme.default_font != null:
			theme.default_font = project_theme.default_font
		theme.default_font_size = FONT_SIZE
		_style_button(theme)
		_style_menu(theme)
		_style_input(theme)
		_style_panels(theme)
		_style_scroll(theme)
		_style_window(theme)
		return theme

	## 建一个纯色圆角框。
	## [param color]：底色。
	## [param radius]：圆角半径。
	## [param margin_h]：左右内边距。
	## [param margin_v]：上下内边距。
	static func flat_box(color: Color, radius: int, margin_h: float, margin_v: float) -> StyleBoxFlat:
		var style := StyleBoxFlat.new()
		style.bg_color = color
		style.set_corner_radius_all(radius)
		style.content_margin_left = margin_h
		style.content_margin_right = margin_h
		style.content_margin_top = margin_v
		style.content_margin_bottom = margin_v
		return style

	## 建一条横栏的底板。
	## [param top_border]：是否画上边框。
	## [param bottom_border]：是否画下边框。
	static func bar_box(top_border: bool, bottom_border: bool) -> StyleBoxFlat:
		var bar := flat_box(COLOR_BAR, 0, 0.0, 0.0)
		bar.border_color = COLOR_LINE
		bar.border_width_top = 1 if top_border else 0
		bar.border_width_bottom = 1 if bottom_border else 0
		return bar

	## 建左右侧栏的底板。
	## [param left_border]：是否画左边框，画了就是右边的面板，不画就是左边的画笔栏。
	static func side_panel(left_border: bool) -> StyleBoxFlat:
		var panel := flat_box(COLOR_PANEL, 0, 0.0, 0.0)
		panel.border_color = COLOR_LINE
		panel.border_width_left = 1 if left_border else 0
		panel.border_width_right = 0 if left_border else 1
		return panel

	static func _style_button(theme: Theme) -> void:
		var flat := flat_box(Color(0.0, 0.0, 0.0, 0.0), 4, 4.0, 4.0)
		theme.set_stylebox("normal", "Button", flat)
		theme.set_stylebox("disabled", "Button", flat)
		theme.set_stylebox("focus", "Button", flat)
		theme.set_stylebox("hover", "Button", flat_box(COLOR_BUTTON_HOVER, 4, 4.0, 4.0))
		theme.set_stylebox("pressed", "Button", flat_box(COLOR_ACCENT, 4, 4.0, 4.0))
		theme.set_stylebox("hover_pressed", "Button", flat_box(COLOR_ACCENT_HOVER, 4, 4.0, 4.0))
		theme.set_color("font_color", "Button", COLOR_TEXT)
		theme.set_color("font_hover_color", "Button", COLOR_TEXT_BRIGHT)
		theme.set_color("font_pressed_color", "Button", COLOR_TEXT_BRIGHT)
		theme.set_color("font_hover_pressed_color", "Button", COLOR_TEXT_BRIGHT)
		theme.set_color("font_focus_color", "Button", COLOR_TEXT)
		theme.set_color("font_disabled_color", "Button", Color(COLOR_TEXT_DIM, 0.5))
		theme.set_color("icon_normal_color", "Button", COLOR_TEXT)
		theme.set_color("icon_hover_color", "Button", COLOR_TEXT_BRIGHT)
		theme.set_color("icon_pressed_color", "Button", COLOR_TEXT_BRIGHT)
		theme.set_color("icon_hover_pressed_color", "Button", COLOR_TEXT_BRIGHT)
		theme.set_color("icon_focus_color", "Button", COLOR_TEXT)
		theme.set_color("icon_disabled_color", "Button", Color(COLOR_TEXT_DIM, 0.45))
		theme.set_constant("h_separation", "Button", 6)
		theme.set_constant("icon_max_width", "Button", 24)

	static func _style_menu(theme: Theme) -> void:
		var flat := flat_box(Color(0.0, 0.0, 0.0, 0.0), 3, 10.0, 4.0)
		theme.set_stylebox("normal", "MenuBar", flat)
		theme.set_stylebox("disabled", "MenuBar", flat)
		theme.set_stylebox("hover", "MenuBar", flat_box(COLOR_BUTTON_HOVER, 3, 10.0, 4.0))
		theme.set_stylebox("pressed", "MenuBar", flat_box(COLOR_BUTTON_PRESSED, 3, 10.0, 4.0))
		theme.set_color("font_color", "MenuBar", COLOR_TEXT)
		theme.set_color("font_hover_color", "MenuBar", COLOR_TEXT_BRIGHT)
		theme.set_color("font_pressed_color", "MenuBar", COLOR_TEXT_BRIGHT)
		theme.set_color("font_focus_color", "MenuBar", COLOR_TEXT)
		theme.set_color("font_disabled_color", "MenuBar", COLOR_TEXT_DIM)
		theme.set_constant("h_separation", "MenuBar", 2)

		var panel := flat_box(COLOR_PANEL, 4, 4.0, 4.0)
		panel.border_color = COLOR_LINE
		panel.set_border_width_all(1)
		theme.set_stylebox("panel", "PopupMenu", panel)
		theme.set_stylebox("hover", "PopupMenu", flat_box(COLOR_ACCENT, 3, 6.0, 2.0))
		var separator := StyleBoxLine.new()
		separator.color = COLOR_LINE
		separator.thickness = 1
		theme.set_stylebox("separator", "PopupMenu", separator)
		theme.set_color("font_color", "PopupMenu", COLOR_TEXT)
		theme.set_color("font_hover_color", "PopupMenu", COLOR_TEXT_BRIGHT)
		theme.set_color("font_disabled_color", "PopupMenu", Color(COLOR_TEXT_DIM, 0.6))
		theme.set_color("font_accelerator_color", "PopupMenu", COLOR_TEXT_DIM)
		theme.set_color("font_separator_color", "PopupMenu", COLOR_TEXT_DIM)
		theme.set_constant("h_separation", "PopupMenu", 16)
		theme.set_constant("v_separation", "PopupMenu", 4)
		theme.set_constant("item_start_padding", "PopupMenu", 10)
		theme.set_constant("item_end_padding", "PopupMenu", 14)

	static func _style_input(theme: Theme) -> void:
		var normal := flat_box(COLOR_FIELD, 3, 6.0, 3.0)
		normal.border_color = COLOR_FIELD_BORDER
		normal.set_border_width_all(1)
		var focus := flat_box(COLOR_FIELD, 3, 6.0, 3.0)
		focus.border_color = COLOR_ACCENT
		focus.set_border_width_all(1)
		theme.set_stylebox("normal", "LineEdit", normal)
		theme.set_stylebox("read_only", "LineEdit", normal)
		theme.set_stylebox("focus", "LineEdit", focus)
		theme.set_color("font_color", "LineEdit", COLOR_TEXT)
		theme.set_color("font_uneditable_color", "LineEdit", COLOR_TEXT_DIM)
		theme.set_color("font_placeholder_color", "LineEdit", Color(COLOR_TEXT_DIM, 0.7))
		theme.set_color("font_selected_color", "LineEdit", COLOR_TEXT_BRIGHT)
		theme.set_color("caret_color", "LineEdit", COLOR_TEXT_BRIGHT)
		theme.set_color("selection_color", "LineEdit", Color(COLOR_ACCENT, 0.7))
		theme.set_color("clear_button_color", "LineEdit", COLOR_TEXT_DIM)
		theme.set_color("clear_button_color_pressed", "LineEdit", COLOR_TEXT_BRIGHT)

		theme.set_color("up_icon_modulate", "SpinBox", COLOR_TEXT)
		theme.set_color("up_hover_icon_modulate", "SpinBox", COLOR_TEXT_BRIGHT)
		theme.set_color("up_pressed_icon_modulate", "SpinBox", COLOR_TEXT_BRIGHT)
		theme.set_color("up_disabled_icon_modulate", "SpinBox", Color(COLOR_TEXT_DIM, 0.5))
		theme.set_color("down_icon_modulate", "SpinBox", COLOR_TEXT)
		theme.set_color("down_hover_icon_modulate", "SpinBox", COLOR_TEXT_BRIGHT)
		theme.set_color("down_pressed_icon_modulate", "SpinBox", COLOR_TEXT_BRIGHT)
		theme.set_color("down_disabled_icon_modulate", "SpinBox", Color(COLOR_TEXT_DIM, 0.5))

	static func _style_panels(theme: Theme) -> void:
		theme.set_color("font_color", "Label", COLOR_TEXT)
		theme.set_stylebox("panel", "PanelContainer", flat_box(COLOR_PANEL, 0, 0.0, 0.0))
		theme.set_stylebox("panel", "TooltipPanel", flat_box(COLOR_TOOLTIP, 3, 6.0, 4.0))
		theme.set_color("font_color", "TooltipLabel", COLOR_TEXT)

	static func _style_scroll(theme: Theme) -> void:
		for type_name: String in ["VScrollBar", "HScrollBar"]:
			theme.set_stylebox("scroll", type_name, flat_box(Color(0.0, 0.0, 0.0, 0.3), 0, 3.0, 3.0))
			theme.set_stylebox("scroll_focus", type_name, flat_box(Color(0.0, 0.0, 0.0, 0.3), 0, 3.0, 3.0))
			theme.set_stylebox("grabber", type_name, flat_box(COLOR_SCROLL, 3, 2.0, 2.0))
			theme.set_stylebox("grabber_highlight", type_name, flat_box(COLOR_SCROLL_HOVER, 3, 2.0, 2.0))
			theme.set_stylebox("grabber_pressed", type_name, flat_box(COLOR_ACCENT, 3, 2.0, 2.0))

	static func _style_window(theme: Theme) -> void:
		var border := flat_box(COLOR_PANEL, 4, 0.0, 0.0)
		border.border_color = COLOR_LINE
		border.set_border_width_all(1)
		theme.set_stylebox("embedded_border", "Window", border)
		theme.set_stylebox("embedded_unfocused_border", "Window", border)
		theme.set_color("title_color", "Window", COLOR_TEXT)
		theme.set_constant("title_height", "Window", 26)
		theme.set_font_size("title_font_size", "Window", 14)
		var dialog := flat_box(COLOR_PANEL, 4, 14.0, 12.0)
		dialog.border_color = COLOR_LINE
		dialog.set_border_width_all(1)
		theme.set_stylebox("panel", "AcceptDialog", dialog)
		theme.set_constant("buttons_separation", "AcceptDialog", 8)
