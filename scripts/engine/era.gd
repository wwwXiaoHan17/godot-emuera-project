extends Node
## Era, 引擎入口
##
## 此类是自动加载单例。
## [br][br]
## 常驻壳 + 命令 API + 输入等待 + 事件循环。
## [br][br]
## 内容脚本的写法：
## [codeblock]
## extends EraEvent
##
## func run(context: EventContext) -> GDScript:
##     Era.print("你醒了过来。")
##     Era.print_button("起床", 0)
##     var picked: int = await Era.input()
##     var 女儿 := context.character(&"daughter")
##     var 生命 := 女儿.get_component(LifeComponent) as LifeComponent
##     生命.hurt(10)
##     return null
## [/codeblock]
## 事件返回下一个事件脚本就继续跑，返回 [code]null[/code] 就结束。
## 没有 goto，也不换场景。

## 文字样式；具体颜色取自 [code]res://scripts/engine/era_palette.tres[/code]。
enum Style { NORMAL, DIM, ACCENT, DANGER }

const PALETTE_PATH := "res://scripts/engine/era_palette.tres"
const SCREEN_SCENE := preload("res://scripts/engine/era_screen.tscn")
const TEXT_ROW_SCENE := preload("res://scripts/engine/rows/text_row.tscn")
const BUTTON_ROW_SCENE := preload("res://scripts/engine/rows/button_row.tscn")
const RULE_ROW_SCENE := preload("res://scripts/engine/rows/rule_row.tscn")
const GRID_ROW_SCENE := preload("res://scripts/engine/rows/grid_row.tscn")
const ASCII_MAP_ROW_SCENE := preload("res://scripts/engine/rows/ascii_map_row.tscn")
const PANEL_BLOCK_SCENE := preload("res://scripts/engine/rows/panel_block.tscn")
const TAB_BLOCK_SCENE := preload("res://scripts/engine/rows/tab_block.tscn")
const GAME_STATE_SCRIPT := preload("res://scripts/engine/game_state.gd")

## 壳所在的画布层。
## [br][br]
## 比普通场景高，保证内容始终在游戏之上。
const LAYER_INDEX := 100

## 整个事件流程跑完时发出（校验场景、将来“回到标题”会用到）。
signal flow_finished

signal _choice_made(id: int)
signal _key_pressed

## 游戏状态（只读引用，内部为 [member _state]）：角色表 + 天数 + 全局标记。
## 只收窄“整体替换”：字段照常读写，但不要 [code]Era.state = 新状态[/code]；
## 换角色表走 [method set_character_book]。
## [br][br]
## 事件里拿角色用入参 context（拿数据用 context，做事用 Era.*）：
## [codeblock]
## context.character(&"daughter")
## context.player
## [/codeblock]
var state: GameState:
	get:
		return _state

## 当前交互对象（对标 Emuera 的 TARGET）：当前命令/口上针对的角色。
## [br][br]
## 用 [method set_target] 设置；执行口上（[method kojo]）期间引擎保证
## [code]target == speaker[/code]，结束后恢复原值。事件里经 [code]context.target[/code] 读取。
var target: Character

var _state: GameState

var _palette: EraPalette
var _screen
var _layer: CanvasLayer
var _pending_buttons: Array[Dictionary] = []
var _active_buttons: Dictionary = {}
var _input_active := false
var _waiting_key := false
var _grid_mode := false
var _grid_columns := 3
var _grid_items: Array = []
var _pending_grids: Array = []
var _active_grids: Array = []
var _panel_mode := false
var _panels: Array = []
var _current_panel: Dictionary = {}
var _hbox_mode := false
var _hbox_items: Array = []
var _hbox_separation := 0
var _tabs_mode := false
var _tabs_rows := 0
var _tabs: Array = []
var _current_tab: Dictionary = {}
var _pending_tab_blocks: Array = []
var _active_tab_blocks: Array = []


func _ready() -> void:
	_palette = load(PALETTE_PATH) as EraPalette
	_state = GAME_STATE_SCRIPT.new() as GameState
	set_process_unhandled_key_input(true)
	set_process_input(true)  # 鼠标点击也要能唤醒 wait_key

	_layer = CanvasLayer.new()
	_layer.name = "EraLayer"
	_layer.layer = LAYER_INDEX
	add_child(_layer)  # 挂在 Era 自己下面：自动加载的 _ready 里不能直接往 root 加子节点
	_screen = SCREEN_SCENE.instantiate()
	_layer.add_child(_screen)


# ---------- 命令：往壳里印东西 ----------

## 追加一行文字。
## [br][br]
## [param text] 支持使用BBCode，使用BBCode时，将生成一份RichTextLabel，否则生成Label
## [br][br]
## [param style] 整行文字颜色，取自调色板。
## [br][br]
## [param align] 直接用 Godot 的 [enum HorizontalAlignment]。
func print(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	_print_text(text, style, align)


## 打印一行，然后等任意键或者鼠标左键。其实就是[method print] 与 [method wait_key] 的语法糖。
## [br][br]
## 调用时必须 [code]await[/code]。忘了 await 会打印并开始等待，但后面的代码会立刻继续。
func print_wait(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	_print_text(text, style, align)
	await wait_key()

	
## 追加一个按钮行。
## [br][br]
## 实际显示为 [code][编号] 文字[/code]，点了返回编号。
## [br][br]
## 写在收集模式里时按“最内层优先”归属：格子 > 横排段 > 面板 > 页签；都不在就是顶层的一行。
func print_button(
	text: String,
	id: int,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	# 格子收集模式下，先放进当前块，end_grid() 时一次画出（动作项）
	if _grid_mode:
		_grid_items.append({"id": id, "text": text, "kind": "action"})
		return
	# 面板 / 页签收集模式下，先放进最内层容器（横排段 > 面板 > 页签），收尾时一次画出
	if _container_add_item({"kind": "button", "id": id, "text": text, "align": align}):
		return
	var row: Variant = BUTTON_ROW_SCENE.instantiate()
	_screen.append_row(row)
	row.setup(text, id, align)
	row.picked.connect(_on_button_picked)
	_pending_buttons.append({"id": id, "row": row})


## 追加一个“选择项”。
## [br][br]
## 选中＝青色、未选＝白色、[param disabled] = true 时灰色且点击无效。
## 点击只切换自己，不会让 [method input] 返回；内容可接句柄的 [code]toggled[/code]
## 信号处理互斥/上限。
## [br][br]
## 写在格子里时是一个格子的选择项；写在面板 / 页签里时就是竖排的一个可切换按钮。
func print_toggle(
	text: String,
	id: int,
	selected: bool = false,
	disabled: bool = false
) -> void:
	if _grid_mode:
		_grid_items.append({
			"id": id,
			"text": text,
			"kind": "toggle",
			"selected": selected,
			"disabled": disabled,
		})
		return
	if _container_add_item({
		"kind": "toggle",
		"id": id,
		"text": text,
		"selected": selected,
		"disabled": disabled,
	}):
		return
	push_warning("Era：print_toggle 只能写在 begin_grid / begin_panel / begin_tab 里")


## 追加一个“纯文字格”（不可点、不带编号）。
## [br][br]
## 用来做状态面板、表头、以及“一行里文字 + 按钮”的混排。
## 颜色取自 [param style]，对齐用 [enum HorizontalAlignment]。
## [br][br]
## 写在格子里时是一个格子的文字格；写在面板 / 页签里时就是一行带样式对齐的普通文字。
func print_cell(
	text: String,
	style: Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	if _grid_mode:
		_grid_items.append({
			"id": -1,
			"text": text,
			"kind": "text",
			"color": _style_color(style),
			"align": align,
		})
		return
	if _container_add_item({
		"kind": "cell",
		"text": text,
		"color": _style_color(style),
		"align": align,
	}):
		return
	push_warning("Era：print_cell 只能写在 begin_grid / begin_panel / begin_tab 里")


## 开始收集一块多列格子；之后用 [method print_toggle] / [method print_button] / [method print_cell] 往里加项，
## [method end_grid] 一次构建并挂上。适合“一行一行写选项，最后排成多列”的写法。
## [br][br]
## 可以写在顶层，也可以嵌在面板（[method begin_panel]）或页签（[method begin_tab]）里；
## 格子里不能再开格子，横排段里也不能开格子。
func begin_grid(columns: int = 3) -> void:
	if _grid_mode:
		push_warning("Era：begin_grid 不能嵌套，先 end_grid")
		return
	if _hbox_mode:
		push_warning("Era：横排段里不能开格子，先 end_hbox")
		return
	_grid_mode = true
	_grid_columns = maxi(1, columns)
	_grid_items.clear()


## 结束收集，构建格子块；返回格子句柄（用它 get_selected / set_disabled / 接 toggled）。
## [br][br]
## 只有格子里的动作项（[method print_button]）会让 [method input] 返回编号；
## 选择项（[method print_toggle]）点击只改自己；文字格（[method print_cell]）不可点。
## [br][br]
## 嵌在面板 / 页签里时不再单独占一行：建好的 [GridRow] 会作为项交给最内层容器
## （面板优先于页签），由面板块 / 页签块一起排版。
func end_grid() -> Variant:
	_grid_mode = false
	var items := _grid_items.duplicate()
	_grid_items.clear()
	if items.is_empty():
		return null

	var row: Variant = GRID_ROW_SCENE.instantiate()
	row.setup(items, _grid_columns, _grid_available_width())
	row.picked.connect(_on_button_picked)
	if _panel_mode or _tabs_mode:
		# 嵌在面板 / 页签里：GridRow 当成一项交给最内层容器，不 append_row。
		# 按钮登记交给外层容器（面板块 / 页签块）去做：数字键过滤要看按钮属于哪个页签，
		# 只认外层的 is_button_active()，GridRow 自己不知道自己在哪一页。
		if _container_add_item({"kind": "grid", "grid": row}):
			return row
	# 顶层（或没有可用的容器）：跟以前一样单独占一行
	_screen.append_row(row)
	_pending_grids.append(row)
	_register_grid_buttons(row, items)
	return row


## 追加一条占满整行的分割线。
## [br][br]
## [param char] 用来重复的符号；重复次数按当前文字区宽度算。
## 写在面板 / 页签里时按那块自己的内容宽度算，作为竖排的一项。
func print_rule(char: String = "╍") -> void:
	if _container_add_item({"kind": "rule", "char": char}):
		return
	var row: Variant = RULE_ROW_SCENE.instantiate()
	_screen.append_row(row)
	row.setup(char, _screen.text_char_count(char))


## 追加一块 eraTW 风格的彩色字符画（一行 = 一个 HBox，数字 = 真按钮）。
## [br][br]
## [param rows] 每行一个字符串；[param color_rows] 每行一个逗号分隔的颜色标记
## （[code]""[/code] 沿用上一格、[code]"def"[/code] / [code]"0"[/code] 默认色、
## [code]"0xRRGGBB"[/code] 具体颜色，其余名字按近似色处理）。
## 行内的半角数字会变成按钮，点它们会让 [method input] 返回对应编号。
## [br][br]
## 返回地图行句柄（可接 [code]picked[/code] 信号、调 [code]make_inert[/code]）。
func print_map(rows: Array, color_rows: Array, default_color: Color = Color(0.78, 0.78, 0.78)) -> Variant:
	if _container_add_item({"kind": "map", "rows": rows, "colors": color_rows, "color": default_color}):
		return null
	var row: Variant = ASCII_MAP_ROW_SCENE.instantiate()
	_screen.append_row(row)
	row.setup(rows, color_rows, default_color)
	row.picked.connect(_on_button_picked)
	for id in row.button_ids():
		_pending_buttons.append({"id": int(id), "row": row})
	return row


## 追加 [param count] 个空行
## [br][br]
## 用空格占高度，和 Emuera 的空行一致。
func print_gap(count: int = 1) -> void:
	for i in count:
		_print_text(" ", Style.NORMAL, HORIZONTAL_ALIGNMENT_LEFT)


# -------------------- EraFlet 面板块 --------------------

## 开始收集一块 EraFlet 面板；之后用 [method begin_panel] / [method end_panel] 逐个描述面板，
## [method end_panels] 一次挂上。
## [br][br]
## 面板里的坐标、大小都由调用方自己写；整块高度 = 所有面板里最长的那块行数 × 26px。
## [br][br]
## 可以写在顶层，也可以写在页签（[method begin_tab]）里；写在格子或横排段里会被警告忽略。
func begin_panels() -> void:
	if _panel_mode:
		push_warning("Era：begin_panels 已经在里面了")
		return
	if _grid_mode or _hbox_mode:
		push_warning("Era：begin_panels 不能写在格子或横排段里")
		return
	_panel_mode = true
	_panels.clear()
	_current_panel = {}
	_hbox_mode = false
	_hbox_items.clear()


## 开始一个面板。
## [br][br]
## [param x] / [param y] 是相对面板块左上角的像素坐标；
## [param width] / [param height] 是面板大小；
## [param rows] 是这块面板占的文字行数（整块高度取所有面板的最大值）。
func begin_panel(x: int, y: int, width: int, height: int, rows: int) -> void:
	if not _panel_mode:
		push_warning("Era：begin_panel 只能写在 begin_panels / end_panels 之间")
		return
	if _hbox_mode:
		push_warning("Era：横排段里不能开面板，先 end_hbox")
		return
	if not _current_panel.is_empty():
		push_warning("Era：上一个面板还没 end_panel")
		return
	_current_panel = {
		"x": x, "y": y, "w": width, "h": height, "rows": rows, "items": [],
	}


## 结束当前面板。
func end_panel() -> void:
	if not _panel_mode:
		push_warning("Era：end_panel 不在面板收集模式里")
		return
	if _hbox_mode:
		push_warning("Era：面板里还有没结束的横排段，先 end_hbox")
		return
	if _current_panel.is_empty():
		push_warning("Era：end_panel 前面没有 begin_panel")
		return
	_panels.append(_current_panel)
	_current_panel = {}


## 在当前面板或当前页签里开一段横排；段里的文字和按钮从左到右排。
## [br][br]
## [param separation] 是段内元素间距（默认 0）。
## [br][br]
## 横排段不能开在格子里，也不能嵌套自己。
func begin_hbox(separation: int = 0) -> void:
	if _hbox_mode:
		push_warning("Era：begin_hbox 不能嵌套")
		return
	if _grid_mode:
		push_warning("Era：格子里的内容不能开横排段，先 end_grid")
		return
	if _panel_mode and _current_panel.is_empty():
		push_warning("Era：begin_hbox 只能写在面板里面")
		return
	if not _panel_mode and not _tabs_mode:
		push_warning("Era：begin_hbox 只能写在面板或页签里面")
		return
	if _tabs_mode and not _panel_mode and _current_tab.is_empty():
		push_warning("Era：begin_hbox 只能写在页签里面")
		return
	_hbox_mode = true
	_hbox_separation = separation
	_hbox_items.clear()


## 结束横排段：段作为一个项交给父容器（面板优先，其次页签）。
func end_hbox() -> void:
	if not _hbox_mode:
		push_warning("Era：end_hbox 前面没有 begin_hbox")
		return
	_hbox_mode = false
	var item := {
		"kind": "hbox",
		"separation": _hbox_separation,
		"items": _hbox_items.duplicate(),
	}
	_hbox_items.clear()
	if _panel_mode and not _current_panel.is_empty():
		_current_panel["items"].append(item)
		return
	if _tabs_mode and not _current_tab.is_empty():
		_current_tab["items"].append(item)
		return
	push_warning("Era：end_hbox 找不到能放这段横排的面板或页签")


## 结束收集，构建整块面板；返回面板块句柄（可接 [code]picked[/code]、调 [code]make_inert[/code]）。
## [br][br]
## 写在顶层时跟以前一样单独占一行；写在页签（[method begin_tab]）里时不再占行，
## 面板块会作为一项交给当前页签排版。
func end_panels() -> Variant:
	if not _panel_mode:
		push_warning("Era：end_panels 不在面板收集模式里")
		return null
	if _hbox_mode:
		end_hbox()
	if not _current_panel.is_empty():
		end_panel()
	_panel_mode = false
	var panels := _panels.duplicate()
	_panels.clear()
	if panels.is_empty():
		return null

	var block: Variant = PANEL_BLOCK_SCENE.instantiate()
	block.picked.connect(_on_button_picked)
	if _tabs_mode:
		# 嵌在页签里：面板块当成一项交给当前页签，不 append_row。
		# 它要等页签块把它挂进树里再 build()——行部件里的 @onready 节点得先进树。
		if not _container_add_item({"kind": "panels", "block": block, "panels": panels}):
			block.free()
			return null
		return block
	_screen.append_row(block)
	block.build(panels)
	for id in block.button_ids():
		_pending_buttons.append({"id": int(id), "row": block})
	return block


## 收集模式下把一项内容放进“最内层”的容器：横排段 > 当前面板 > 当前页签。
## [br][br]
## 都不在收集模式时返回 [code]false[/code]，由调用方退回顶层的一行。
func _container_add_item(item: Dictionary) -> bool:
	if _hbox_mode:
		_hbox_items.append(item)
		return true
	if _panel_mode:
		if _current_panel.is_empty():
			push_warning("Era：面板模式下的内容要写在 begin_panel / end_panel 之间")
			return false
		_current_panel["items"].append(item)
		return true
	if _tabs_mode:
		if _current_tab.is_empty():
			push_warning("Era：页签模式下的内容要写在 begin_tab / end_tab 之间")
			return false
		_current_tab["items"].append(item)
		return true
	return false


## 格子要用的可用宽度：嵌在面板里按面板宽度，嵌在页签里按文字区宽度。
func _grid_available_width() -> float:
	if _panel_mode and not _current_panel.is_empty():
		return maxf(float(int(_current_panel.get("w", 0))) - 16.0, 60.0)
	if _tabs_mode:
		return maxf(_screen.text_width() - 16.0, 60.0)
	return _screen.text_width()


## 把格子里的动作项登记进本轮按钮表（嵌进面板 / 页签的格子也要能选）。
func _register_grid_buttons(row: Variant, items: Array) -> void:
	for item in items:
		if not (item is Dictionary):
			continue
		if str(item.get("kind", "")) == "action":
			_pending_buttons.append({"id": int(item.get("id", -1)), "row": row})


# -------------------- EraTab 页签块 --------------------

## 开始收集一块带页签的死框；之后用 [method begin_tab] / [method end_tab] 逐个描述页签，
## [method end_tabs] 一次挂上。
## [br][br]
## [param rows] 必填：整块占的文字行数（数字键 / 布局都按它算）。
## 整块高度 = 页签条（含面板留白）+ [param rows] × 26px，放不下的内容会被裁掉并告警。
## [br][br]
## 页签块只能写在顶层：写在面板、格子、横排段或另一个页签里都会被警告忽略。
func begin_tabs(rows: int) -> void:
	if _tabs_mode:
		push_warning("Era：begin_tabs 已经在里面了")
		return
	if _panel_mode or _grid_mode or _hbox_mode:
		push_warning("Era：begin_tabs 只能写在顶层（不能放进面板 / 格子 / 横排里）")
		return
	if rows <= 0:
		push_warning("Era：begin_tabs 的 rows 应该大于 0，已按 1 行处理")
	rows = maxi(1, rows)
	_tabs_mode = true
	_tabs_rows = rows
	_tabs.clear()
	_current_tab = {}


## 开始一个页签。
## [br][br]
## [param title] 是页签条上显示的文字。
## 上一个页签还没 [method end_tab] 时（包括它里面没关的格子 / 横排段），
## 会先警告再自动收尾，不会丢内容。
func begin_tab(title: String) -> void:
	if not _tabs_mode:
		push_warning("Era：begin_tab 只能写在 begin_tabs / end_tabs 之间")
		return
	if not _current_tab.is_empty():
		push_warning("Era：上一个页签还没 end_tab，已自动收尾")
		end_tab()
	_current_tab = {"title": title, "items": []}


## 结束当前页签。
## [br][br]
## 页签里还开着的格子 / 横排段会先自动收尾（各自会有一条警告）。
func end_tab() -> void:
	if not _tabs_mode:
		push_warning("Era：end_tab 不在页签收集模式里")
		return
	if _current_tab.is_empty():
		push_warning("Era：end_tab 前面没有 begin_tab")
		return
	_close_tab_collectors()
	_tabs.append(_current_tab)
	_current_tab = {}


## 结束收集，构建并挂上整块页签；返回页签块句柄。
## [br][br]
## 句柄上有 [code]get_current_tab / set_current_tab / set_tab_title / tab_count[/code]、
## [code]get_selected / set_disabled / is_button_active / button_ids / make_inert[/code]，
## 以及 [code]picked / toggled[/code] 两个信号。
## [br][br]
## 还没 [method end_tab] 的页签会自动收尾；一个页签都没有时返回 [code]null[/code]。
func end_tabs() -> Variant:
	if not _tabs_mode:
		push_warning("Era：end_tabs 不在页签收集模式里")
		return null
	if not _current_tab.is_empty():
		push_warning("Era：end_tabs 前还有没 end_tab 的页签，已自动收尾")
		end_tab()
	elif _grid_mode or _hbox_mode:
		# 没有开着页签、却留着没收尾的格子 / 横排段：也一并收掉，别把状态带到下一块
		_close_tab_collectors()
	_tabs_mode = false
	var tabs := _tabs.duplicate()
	_tabs.clear()
	var rows := _tabs_rows
	_tabs_rows = 0
	if tabs.is_empty():
		return null

	var block: Variant = TAB_BLOCK_SCENE.instantiate()
	_screen.append_row(block)
	block.build(tabs, rows, _screen.text_width())
	block.picked.connect(_on_button_picked)
	for id in block.button_ids():
		_pending_buttons.append({"id": int(id), "row": block})
	_pending_tab_blocks.append(block)
	return block


## 收尾页签里还开着的格子 / 横排段（顺序跟收集时的嵌套顺序相反）。
func _close_tab_collectors() -> void:
	if _grid_mode:
		push_warning("Era：页签里还有没 end_grid 的格子，已自动收尾")
		end_grid()
	if _hbox_mode:
		push_warning("Era：页签里还有没 end_hbox 的横排段，已自动收尾")
		end_hbox()


## 清空屏幕，并丢弃所有还没用上的按钮（页签的收集状态也一起丢掉）。
func clear() -> void:
	_screen.clear_rows()
	_pending_buttons.clear()
	_active_buttons.clear()
	_pending_grids.clear()
	_grid_mode = false
	_grid_items.clear()
	_panel_mode = false
	_panels.clear()
	_current_panel = {}
	_hbox_mode = false
	_hbox_items.clear()
	_tabs_mode = false
	_tabs_rows = 0
	_tabs.clear()
	_current_tab = {}
	_pending_tab_blocks.clear()
	_active_tab_blocks.clear()


# -------------------- 等待玩家 --------------------

## 等玩家点动作按钮（或按数字键），返回选中编号。
## [br][br]
## 格子里的选择项（toggle）点击不会让它返回，只切换自己。
## [br][br]
## 页签块只把“当前显示页签”里的按钮登记进本轮：隐藏页签的按钮按数字键选不中
## （行部件有 [code]is_button_active()[/code] 就按它过滤，其他行默认全算）。
func input() -> int:
	_active_buttons.clear()
	for entry in _pending_buttons:
		var row: Variant = entry["row"]
		if row != null and is_instance_valid(row) and row.has_method("is_button_active"):
			if not bool(row.is_button_active(int(entry["id"]))):
				continue
		_active_buttons[entry["id"]] = row
	_pending_buttons.clear()

	_active_grids.clear()
	for grid in _pending_grids:
		_active_grids.append(grid)
	_pending_grids.clear()

	_active_tab_blocks.clear()
	for block in _pending_tab_blocks:
		_active_tab_blocks.append(block)
	_pending_tab_blocks.clear()

	_input_active = true
	var picked: Variant = await _choice_made
	_input_active = false

	for row in _active_buttons.values():
		row.make_inert()
	_active_buttons.clear()
	for grid in _active_grids:
		grid.make_inert()
	_active_grids.clear()
	for block in _active_tab_blocks:
		block.make_inert()
	_active_tab_blocks.clear()
	return int(picked)


## 等任意键、或鼠标左键点击。
func wait_key() -> void:
	_waiting_key = true
	await _key_pressed
	_waiting_key = false


# -------------------- 事件循环 --------------------

## 启动第一个事件
## [br][br]
## 之后由每个事件 [code]run()[/code] 函数的返回值接力。如果[code]return null[/code]，则停止接力。
## [br][br]
## 会先等壳完成一次排版：第一行要按真实宽度算分割线字数。
func start(event_script: GDScript) -> void:
	var guard := 0
	while _screen == null or _screen.text_width() <= 0.0:
		await get_tree().process_frame
		guard += 1
		if guard > 30:
			push_warning("Era：等壳排版超过 30 帧，按当前值继续")
			break
	_run_flow(event_script)


## 挂载一个特殊页面（[code].tscn[/code]，根脚本继承 [code]EraScreenPage[/code]）。
## [br][br]
## [param data] 在页面进入场景树之前交给页面的 [code]configure()[/code]；
## 页面不读取全局状态，只使用这里传入的数据。页面发 [code]finished(result)[/code]
## 后拿掉并把 result 返回。全程不换场景；页面拿掉后文字流和历史都还在。
func show_screen(scene: PackedScene, data: Dictionary = {}) -> Variant:
	var page: Variant = scene.instantiate()
	if page.has_method("configure"):
		page.configure(data)
	_screen.show_page(page)
	var result: Variant = await page.finished
	_screen.hide_page(page)
	return result


## 按 id 取角色。引擎内部/测试用；内容脚本在事件里用
## [code]context.character(&"daughter")[/code]（拿数据用 context，做事用 Era.*）。
func character(id: StringName) -> Character:
	if state == null or state.character_book == null:
		return null
	return state.character_book.find(id)


## 引擎侧装配写入口：替换 [member state] 里的角色表（对标启动/读档时的整表挂载）。
## [codeblock]
## Era.set_character_book(book)
## [/codeblock]
func set_character_book(book: CharacterBook) -> void:
	if _state == null:
		_state = GAME_STATE_SCRIPT.new() as GameState
	_state.character_book = book


## 设置当前交互对象（对标 Emuera 的 TARGET）；传 [code]null[/code] 表示清除。
## [codeblock]
## Era.set_target(context.character(&"daughter"))
## [/codeblock]
func set_target(character: Character) -> void:
	target = character


## 运行[method Era.kojo]方法会调用一段口上，也就是[i]kojo[/i]。
## [br][br]
## [b]原理:[/b]找角色的 [KojoComponent]，调用[param KojoComponent.book]里注册的事件函数。
## [br][br]
## [param speaker]: 说话人。传入一个属于[Character]类的变量。然后判断该[Character]是否装配[KojoComponent]，如果没有则返回[code]null[/code]。
## 口上执行期间引擎保证 [code]Era.target == speaker[/code]（对标 Emuera 的 TARGET 联动），结束后恢复原值。
## [br][br]
## [param event_name]: 传入一个[StringName]类型的变量，然后在[Character]的[param KojoComponent.book]中，根据[param event_name]
## 寻找对应的[code]Callable[/code][i](也就是使用事件函数)[/i]
## [br][br]
## [b]注意[/b]:事件函数就是一个普通 GDScript。它在[KojoBook]类中完成注册。[i](详细你可以去看看[KojoBook]类的注释)[/i]
## 你可以在事件函数里面写入所有的Era命令。
## [codeblock]
## func _morning(context: KojoContext) -> Variant:
##     Era.print("Hello, %s" % context.speaker.name_for(context.player))
##     return null
## [/codeblock]
## [param extras]: 调用者临时数据；放进 [member KojoContext.extras]，不会覆盖固定字段。
## 固定字段是 [code]speaker / player / state[/code]；口上组件可从
## [code]context.speaker.get_component(KojoComponent)[/code] 取得。
## [br][br]
## 引擎每次新建 [KojoContext] 并等事件函数执行完。
func kojo(speaker: Character, event_name: StringName, extras: Dictionary = {}) -> Variant:
	if speaker == null:
		push_warning("Era.kojo：角色为空")
		return null
	var kojo_component := speaker.get_component(KojoComponent) as KojoComponent
	if kojo_component == null or kojo_component.book == null:
		push_warning("Era.kojo：角色「%s」没有口上组件或口上书" % speaker.id)
		return null
	var callable := kojo_component.book.get_event(event_name)
	if not callable.is_valid():
		push_warning("Era.kojo：角色「%s」的口上里没有事件「%s」" % [speaker.id, event_name])
		return null
	if not kojo_component.is_event_enabled(event_name):
		push_warning("Era.kojo：角色「%s」的口上事件「%s」已被关掉" % [speaker.id, event_name])
		return null

	kojo_component.bump_counter(event_name)
	var context := KojoContext.new()
	context.speaker = speaker
	context.player = _protagonist()
	context.state = state
	context.extras = extras.duplicate(true)
	# 口上执行期间保证 Era.target == speaker；结束后恢复调用前的 target。
	var previous_target := target
	target = speaker
	var result: Variant = await callable.call(context)
	target = previous_target
	return result


## 当前屏幕行数（校验场景用）。
func row_count() -> int:
	return _screen.row_count()


func _protagonist() -> Character:
	if state == null or state.character_book == null:
		return null
	return state.character_book.find(state.character_book.protagonist_id)


# ---------- 内部 ----------

func _run_flow(first_script: GDScript) -> void:
	var next_script: GDScript = first_script
	while next_script != null:
		var event: Variant = next_script.new()
		# 每事件一包：主角中途换绑后，下一个事件拿到新值。
		var context := EventContext.new()
		context.state = state
		context.player = _protagonist()
		var result: Variant = await event.run(context)
		next_script = result as GDScript
	flow_finished.emit()


func _print_text(text: String, style: Style, align: HorizontalAlignment) -> void:
	if _container_add_item({"kind": "text", "text": text, "color": _style_color(style), "align": align}):
		return
	var row: Variant = TEXT_ROW_SCENE.instantiate()
	_screen.append_row(row)
	row.setup(text, _style_color(style), align)


func _on_button_picked(id: int) -> void:
	_choose(id)


## 只接受“这一轮”的按钮；旧按钮和旧编号会被忽略。
func _choose(id: int) -> void:
	if not _input_active:
		return
	if not _active_buttons.has(id):
		return
	_choice_made.emit(id)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	var key := key_event.keycode

	if _input_active:
		var digit := -1
		if key >= KEY_0 and key <= KEY_9:
			digit = key - KEY_0
		elif key >= KEY_KP_0 and key <= KEY_KP_9:
			digit = key - KEY_KP_0
		if digit >= 0:
			_choose(digit)
			get_viewport().set_input_as_handled()
		return

	if _waiting_key:
		_resolve_key()
		get_viewport().set_input_as_handled()


## 鼠标左键点击也算“任意键”。
## [br][br]
## 用 [code]_input[/code] 而不是 [code]_unhandled_input[/code]：
## 背景 ColorRect 会把点击吃掉，等不到 unhandled。
func _input(event: InputEvent) -> void:
	if not _waiting_key:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		_resolve_key()


## 模拟“按了一个键 / 点了一下”（校验场景也直接调它）。
func _resolve_key() -> void:
	if not _waiting_key:
		return
	_waiting_key = false
	_key_pressed.emit()


func _style_color(style: Style) -> Color:
	match style:
		Style.DIM:
			return _palette.dim
		Style.ACCENT:
			return _palette.accent
		Style.DANGER:
			return _palette.danger
		_:
			return _palette.normal
