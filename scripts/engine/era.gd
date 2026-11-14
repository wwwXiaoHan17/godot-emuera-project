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
## 本轮输入等待的按钮登记：id -> Array（同一个编号可能被多个块各登记一次）。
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
## [param text]：  支持使用BBCode，使用BBCode时，将生成一份RichTextLabel，否则生成Label
## [br][br]
## [param style]： 整行文字颜色，取自调色板。
## [br][br]
## [param align]： 直接用 Godot 的 [enum HorizontalAlignment]。
func print(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	_print_text(text, style, align)


## 打印一行，然后等任意键或者鼠标左键。本质上是[method print] 与 [method wait_key] 的语法糖。
## [br][br]
## 调用时必须 [code]await[/code]。忘了 await 会打印并开始等待，但后面的代码会立刻继续。
## [codeblock]
## await print_wait("你好啊")
## [/codeblock]
func print_wait(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	_print_text(text, style, align)
	await wait_key()

	
## 追加一个按钮行。
## [br][br]
## 默认显示为 [code][编号] 文字[/code]，点了返回编号。
## [br][br]
## [param hide_number]：为 [code]true[/code] 时只显示 [param text]，不带 [code][编号] [/code] 前缀；
## 按钮仍然按 [param id] 参与 [method input]（适合“角色名字 / 性别”这种不需要编号的按钮）。
## [br][br]
## 写在收集模式里时按“最内层优先”归属：格子 > 横排段 > 面板 > 页签；都不在就是顶层的一行。
func print_button(
	text: String,
	id: int,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	hide_number: bool = false
) -> void:
	# 格子收集模式下，先放进当前块，end_grid() 时一次画出（动作项）
	if _grid_mode:
		_grid_items.append({
			"id": id, "text": text, "kind": "action", "hide_number": hide_number,
		})
		return
	# 面板 / 页签收集模式下，先放进最内层容器（横排段 > 面板 > 页签），收尾时一次画出
	if _container_add_item({
		"kind": "button", "id": id, "text": text, "align": align, "hide_number": hide_number,
	}):
		return
	var row: Variant = BUTTON_ROW_SCENE.instantiate()
	_screen.append_row(row)
	row.setup(text, id, align, hide_number)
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
	return _commit_grid(items, _grid_columns, _grid_available_width(), _panel_mode or _tabs_mode)


## 格子提交：end_grid 与链式 [code]Era.show(Era.grid(...))[/code] 共用的同一段构建体
## （自旧 end_grid 体自 [code]GRID_ROW_SCENE.instantiate()[/code] 起逐字抽取，行为等价）。
## [br][br]
## [param nested] = true 表示当前在面板 / 页签收集模式里：GridRow 当成一项交给最内层容器；
## 交给容器失败（比如页签模式里没开着页签）时仍落回顶层单独占一行。
func _commit_grid(items: Array, columns: int, available_width: float, nested: bool) -> Variant:
	if items.is_empty():
		return null

	var row: Variant = GRID_ROW_SCENE.instantiate()
	row.setup(items, columns, available_width)
	row.picked.connect(_on_button_picked)
	if nested:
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


# ---------- 链式 builder ----------

## Era 链式 builder 的脚本。两套词汇：[code]Era.print*[/code] 叙事流不动；
## 链式树用下面的名词工厂（[code]Era.tabs(20).child(Era.tab("t").child(Era.text("x")))[/code]），
## 用 [method show] / [method screen] 提交。builder 只收集与命令式 API 完全相同的
## 数据字典，提交走同一套 [code]_commit_*[/code] 助手（与 end_* 行为等价）。
## 用 [code]preload + .new()[/code]，不依赖全局类缓存。
const EraNodeBuilder := preload("res://scripts/engine/builders/era_node_builder.gd")
const EraTextBuilder := preload("res://scripts/engine/builders/era_text_builder.gd")
const EraTextWaitBuilder := preload("res://scripts/engine/builders/era_text_wait_builder.gd")
const EraButtonBuilder := preload("res://scripts/engine/builders/era_button_builder.gd")
const EraToggleBuilder := preload("res://scripts/engine/builders/era_toggle_builder.gd")
const EraCellBuilder := preload("res://scripts/engine/builders/era_cell_builder.gd")
const EraRuleBuilder := preload("res://scripts/engine/builders/era_rule_builder.gd")
const EraGapBuilder := preload("res://scripts/engine/builders/era_gap_builder.gd")
const EraMapBuilder := preload("res://scripts/engine/builders/era_map_builder.gd")
const EraHBoxBuilder := preload("res://scripts/engine/builders/era_hbox_builder.gd")
const EraGridBuilder := preload("res://scripts/engine/builders/era_grid_builder.gd")
const EraPanelBuilder := preload("res://scripts/engine/builders/era_panel_builder.gd")
const EraPanelsBuilder := preload("res://scripts/engine/builders/era_panels_builder.gd")
const EraTabBuilder := preload("res://scripts/engine/builders/era_tab_builder.gd")
const EraTabsBuilder := preload("res://scripts/engine/builders/era_tabs_builder.gd")


## 文字行 builder；样式颜色按 [code]_style_color[/code] 同表换算后收进字典。
func text(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> EraTextBuilder:
	return EraTextBuilder.new(text, _style_color(style), align)


## 等待文字行 builder：提交时先上屏这一行、再等任意键。
## [br][br]
## 只能放在 [method screen] 的数组里（单块也传 [method screen]，它收单 builder 或数组）；
## 写进 [method show] 或容器（页签/面板/格子/横排）会被警告忽略。
## [method screen] 因此可能挂起——**调用必须写 [code]await[/code]**（不含 wait 时 await 无害）。
## [codeblock]
## await Era.screen([Era.text("行1"), Era.text_wait("行2，停一下"), Era.text("行3")])
## await Era.screen(Era.text_wait("顶层单行等键"))
## [/codeblock]
func text_wait(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> EraTextWaitBuilder:
	return EraTextWaitBuilder.new(text, _style_color(style), align)


## 动作按钮 builder；[param hide_number] 为 true 时按钮文字不带 [code][编号][/code] 前缀。
func btn(
	text: String,
	id: int,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	hide_number: bool = false
) -> EraButtonBuilder:
	return EraButtonBuilder.new(text, id, align, hide_number)


## 选择项 builder；点击只切换自己，不会让 [method input] 返回。
func toggle(text: String, id: int, selected: bool = false, disabled: bool = false) -> EraToggleBuilder:
	return EraToggleBuilder.new(text, id, selected, disabled)


## 纯文字格 builder（不可点、不带编号）。
func cell(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> EraCellBuilder:
	return EraCellBuilder.new(text, _style_color(style), align)


## 分割线 builder。
func rule(char: String = "╍") -> EraRuleBuilder:
	return EraRuleBuilder.new(char)


## 空行 builder。
func gap(count: int = 1) -> EraGapBuilder:
	return EraGapBuilder.new(count)


## eraTW 风格字符画 builder。
func map(rows: Array, color_rows: Array, default_color: Color = Color(0.78, 0.78, 0.78)) -> EraMapBuilder:
	return EraMapBuilder.new(rows, color_rows, default_color)


## 横排段 builder；只能作为面板 / 页签的孩子。
func hbox(separation: int = 0) -> EraHBoxBuilder:
	return EraHBoxBuilder.new(separation)


## 多列格子 builder；可顶层提交，也可作为面板 / 页签的孩子。
func grid(columns: int = 3) -> EraGridBuilder:
	return EraGridBuilder.new(columns)


## 单个 EraFlet 面板 builder；只能作为 [method panels] 的孩子。
func panel(x: int, y: int, width: int, height: int, rows: int) -> EraPanelBuilder:
	return EraPanelBuilder.new(x, y, width, height, rows)


## 面板块 builder；可顶层提交，也可作为页签的孩子。
func panels() -> EraPanelsBuilder:
	return EraPanelsBuilder.new()


## 单个页签 builder；只能作为 [method tabs] 的孩子。
func tab(title: String) -> EraTabBuilder:
	return EraTabBuilder.new(title)


## 页签块 builder；只能顶层提交（[param rows] 是整块占的文字行数）。
func tabs(rows: int) -> EraTabsBuilder:
	return EraTabsBuilder.new(rows)


## 单块提交：返回构建产物（行场景 / 块节点），顶层提交。
## [br][br]
## 按产物类型分派：tabs / panels / grid 走对应 [code]_commit_*[/code]；
## 叶子走 [method _commit_top_item]；hbox / panel / tab 裸顶层只警告不构建
## （它们只能作为容器孩子）。
## [br][br]
## [b]on_build / 属性回调语义[/b]：提交产物节点构建后按 [code]apply_properties[/code] 回调；
## 叶子嵌在容器内时没有独立节点、不回调（show 只对顶层产物回调）。
func show(builder: EraNodeBuilder) -> Variant:
	if builder == null:
		return null
	if is_instance_of(builder, EraTextWaitBuilder):
		push_warning("Era：text_wait 要用 await Era.screen(...) 提交（show 不等键）")
		builder._mark_consumed()
		return null
	var product: Variant = null
	var b: Variant = builder
	if is_instance_of(builder, EraTabsBuilder):
		product = _commit_tabs(_fluent_tabs(b), int(b.rows))
	elif is_instance_of(builder, EraPanelsBuilder):
		product = _commit_panels_top(_fluent_panels(b))
	elif is_instance_of(builder, EraGridBuilder):
		var grid_item: Dictionary = builder.to_item()
		product = _commit_grid(
			grid_item.get("items", []),
			int(grid_item.get("columns", 3)),
			_grid_available_width(),
			_panel_mode or _tabs_mode
		)
	elif is_instance_of(builder, EraHBoxBuilder) or is_instance_of(builder, EraPanelBuilder) or is_instance_of(builder, EraTabBuilder):
		push_warning("Era：hbox/panel 只能作为容器孩子")
		builder._mark_consumed()
		return null
	else:
		product = _commit_top_item(builder.to_item())
	if product != null:
		builder.apply_properties(product)
	builder._mark_consumed()
	return product


## 按序提交每个非 null 孩子（不清屏：之前的行还在），返回产物数组。
## [br][br]
## 含 [method text_wait] 时逐行等键：**调用必须写 [code]await[/code]**
## （不含 wait 时 await 无害）。
## [br][br]
## GDScript 不支持用户可变参数（[code]*children[/code] 解析不过），所以两种传法都收：
## 单个 builder（[code]await Era.screen(Era.tabs(...))[/code]，试点事件就这么写）或
## builder 数组（[code]await Era.screen([a, b, c])[/code]）；数组里的 null 会被跳过。
func screen(children) -> Array:
	var products: Array = []
	if children == null:
		return products
	if is_instance_of(children, EraNodeBuilder):
		products.append(await _screen_one(children))
		return products
	if not (children is Array):
		push_warning("Era：screen 收单个 builder 或 builder 数组")
		return products
	for child in children:
		if child == null:
			continue
		products.append(await _screen_one(child))
	return products


## 单个孩子的提交：text_wait 走「上屏→等键」，其余走 [method show]。
## [method screen] 是协程（可能停键），调用点必须写 [code]await[/code]。
func _screen_one(builder: Variant) -> Variant:
	if is_instance_of(builder, EraTextWaitBuilder):
		var product: Variant = _commit_top_item(builder.to_item())
		if product != null:
			builder.apply_properties(product)
			builder._mark_consumed()
			await wait_key()
		return product
	return show(builder)


## 顶层叶子提交：走与 print_* 完全相同的现管线（含格子 / 容器收集模式的中途拦截），
## 各分支逐字段镜像 [method print] / [method print_button] / [method print_toggle] /
## [method print_cell] / [method print_rule] / [method print_map] / [method print_gap]。
## 返回新建的行节点；被收进格子 / 容器或被警告忽略时返回 [code]null[/code]。
func _commit_top_item(item: Dictionary) -> Variant:
	var kind := str(item.get("kind", ""))
	if kind == "text_wait":
		kind = "text"
	match kind:
		"text":
			if _container_add_item(item):
				return null
			var text_row: Variant = TEXT_ROW_SCENE.instantiate()
			_screen.append_row(text_row)
			text_row.setup(
				str(item.get("text", "")),
				item.get("color", _style_color(Style.NORMAL)),
				int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT))
			)
			return text_row
		"button":
			if _grid_mode:
				_grid_items.append({
					"id": int(item.get("id", -1)), "text": str(item.get("text", "")),
					"kind": "action", "hide_number": bool(item.get("hide_number", false)),
				})
				return null
			if _container_add_item(item):
				return null
			var button_row: Variant = BUTTON_ROW_SCENE.instantiate()
			_screen.append_row(button_row)
			button_row.setup(
				str(item.get("text", "")),
				int(item.get("id", -1)),
				int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT)),
				bool(item.get("hide_number", false))
			)
			button_row.picked.connect(_on_button_picked)
			_pending_buttons.append({"id": int(item.get("id", -1)), "row": button_row})
			return button_row
		"toggle":
			if _grid_mode:
				_grid_items.append({
					"id": int(item.get("id", -1)),
					"text": str(item.get("text", "")),
					"kind": "toggle",
					"selected": bool(item.get("selected", false)),
					"disabled": bool(item.get("disabled", false)),
				})
				return null
			if _container_add_item(item):
				return null
			push_warning("Era：print_toggle 只能写在 begin_grid / begin_panel / begin_tab 里")
			return null
		"cell":
			if _grid_mode:
				_grid_items.append({
					"id": -1,
					"text": str(item.get("text", "")),
					"kind": "text",
					"color": item.get("color", _style_color(Style.NORMAL)),
					"align": int(item.get("align", HORIZONTAL_ALIGNMENT_LEFT)),
				})
				return null
			if _container_add_item(item):
				return null
			push_warning("Era：print_cell 只能写在 begin_grid / begin_panel / begin_tab 里")
			return null
		"rule":
			if _container_add_item(item):
				return null
			var rule_row: Variant = RULE_ROW_SCENE.instantiate()
			_screen.append_row(rule_row)
			var rule_char := str(item.get("char", "╍"))
			rule_row.setup(rule_char, _screen.text_char_count(rule_char))
			return rule_row
		"map":
			if _container_add_item(item):
				return null
			var map_row: Variant = ASCII_MAP_ROW_SCENE.instantiate()
			_screen.append_row(map_row)
			map_row.setup(item.get("rows", []), item.get("colors", []), item.get("color", Color(0.78, 0.78, 0.78)))
			map_row.picked.connect(_on_button_picked)
			for id in map_row.button_ids():
				_pending_buttons.append({"id": int(id), "row": map_row})
			return map_row
		"gap":
			for i in int(item.get("count", 1)):
				_print_text(" ", Style.NORMAL, HORIZONTAL_ALIGNMENT_LEFT)
			return null
		_:
			push_warning("Era：链式提交遇到未知项 kind「%s」" % str(item.get("kind", "")))
			return null


## 组装容器 builder 的孩子为“现管线”要的项数组：叶子取 [method EraNodeBuilder.to_item]；
## gap 展开成空格文字行（与 print_gap 在容器里的落法一致）；grid / panels 换成带节点的项
## （与 end_grid / end_panels 嵌套分支一致）；不允许的孩子（页签、裸面板）警告跳过。
## [br][br]
## [param grid_width] 嵌套格子用的可用宽度（面板宽 - 16 或文字区宽 - 16，
## 与 [method _grid_available_width] 同表）。
func _fluent_items(children: Array, grid_width: float, allow_panels: bool) -> Array:
	var items: Array = []
	for child in children:
		var c: Variant = child
		if is_instance_of(c, EraTabBuilder) or is_instance_of(c, EraTabsBuilder):
			push_warning("Era：页签只能由 Era.tabs 在顶层提交（不能作为容器孩子）")
			continue
		if is_instance_of(c, EraPanelBuilder):
			push_warning("Era：面板要写在 Era.panels() 里（Era.panel 不能单独作为孩子）")
			continue
		if is_instance_of(c, EraTextWaitBuilder):
			push_warning("Era：text_wait 不能写进容器（页签/面板/格子/横排），只能放 screen 数组")
			continue
		if is_instance_of(c, EraGridBuilder):
			var grid_item: Dictionary = c.to_item()
			var grid_row: Variant = GRID_ROW_SCENE.instantiate()
			grid_row.setup(grid_item.get("items", []), int(grid_item.get("columns", 3)), grid_width)
			grid_row.picked.connect(_on_button_picked)
			items.append({"kind": "grid", "grid": grid_row})
			continue
		if is_instance_of(c, EraPanelsBuilder):
			if not allow_panels:
				push_warning("Era：面板块不能嵌在面板里（Era.panels 只能写在顶层或页签里）")
				continue
			var panels_item: Dictionary = c.to_item()
			items.append(_commit_panels_into_tab(panels_item.get("panels", [])))
			continue
		var d: Dictionary = c.to_item()
		if str(d.get("kind", "")) == "gap":
			for i in int(d.get("count", 1)):
				items.append({
					"kind": "text",
					"text": " ",
					"color": _style_color(Style.NORMAL),
					"align": HORIZONTAL_ALIGNMENT_LEFT,
				})
		else:
			items.append(d)
	return items


## 组装 [method tabs] 的页签数组：每个 Era.tab → [code]{title, items}[/code]，
## items 走 [method _fluent_items]（嵌套格子按文字区宽 - 16 量，与页签里的
## [method _grid_available_width] 同表）。
func _fluent_tabs(tabs_builder: Variant) -> Array:
	var tabs: Array = []
	for child in tabs_builder.child_builders:
		var c: Variant = child
		if is_instance_of(c, EraTabBuilder):
			var tab_item: Dictionary = c.to_item()
			tab_item["items"] = _fluent_items(c.child_builders, maxf(_screen.text_width() - 16.0, 60.0), true)
			tabs.append(tab_item)
		else:
			push_warning("Era：Era.tabs 的孩子只能是 Era.tab")
	return tabs


## 组装 [method panels] 的面板数组：每个 Era.panel → [code]{x, y, w, h, rows, items}[/code]
## （嵌套格子按面板宽 - 16 量，与 [method _grid_available_width] 同表）。
func _fluent_panels(panels_builder: Variant) -> Array:
	var panels: Array = []
	for child in panels_builder.child_builders:
		var c: Variant = child
		if is_instance_of(c, EraPanelBuilder):
			var panel_item: Dictionary = c.to_item()
			panel_item["items"] = _fluent_items(
				c.child_builders,
				maxf(float(int(panel_item.get("w", 0))) - 16.0, 60.0),
				false
			)
			panels.append(panel_item)
		else:
			push_warning("Era：Era.panels 的孩子只能是 Era.panel")
	return panels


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

	if _tabs_mode:
		# 嵌在页签里：面板块当成一项交给当前页签，不 append_row。
		# 它要等页签块把它挂进树里再 build()——行部件里的 @onready 节点得先进树。
		var nested_item: Dictionary = _commit_panels_into_tab(panels)
		var nested_block: Variant = nested_item["block"]
		if not _container_add_item(nested_item):
			nested_block.free()
			return null
		return nested_block
	return _commit_panels_top(panels)


## 顶层面板块提交：end_panels 顶层分支与链式 [code]Era.show(Era.panels())[/code] 共用
## （自旧 end_panels 体逐字抽取，行为等价）。
func _commit_panels_top(panels: Array) -> Variant:
	if panels.is_empty():
		return null
	var block: Variant = PANEL_BLOCK_SCENE.instantiate()
	block.picked.connect(_on_button_picked)
	_screen.append_row(block)
	block.build(panels)
	for id in block.button_ids():
		_pending_buttons.append({"id": int(id), "row": block})
	return block


## 页签里面板块提交：只造节点带数据、不提前 build（自旧 end_panels 页签分支逐字抽取）。
## [br][br]
## build 由页签块把它挂进树里之后做——行部件里的 @onready 节点得先进树。
func _commit_panels_into_tab(panels: Array) -> Dictionary:
	var block: Variant = PANEL_BLOCK_SCENE.instantiate()
	block.picked.connect(_on_button_picked)
	return {"kind": "panels", "block": block, "panels": panels}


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

	return _commit_tabs(tabs, rows)


## 页签块提交：end_tabs 与链式 [code]Era.show(Era.tabs(...))[/code] 共用
## （自旧 end_tabs 体自 [code]TAB_BLOCK_SCENE.instantiate()[/code] 起逐字抽取，行为等价）。
func _commit_tabs(tabs: Array, rows: int) -> Variant:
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
## 开始时把本轮所有按钮都登记下来（同一编号可能被多个块分别登记），
## 真正选择时再逐个问行部件的 [code]is_button_active()[/code]：
## 页签块只让“当前显示页签”里的按钮返回编号。所以等待期间切换页签后，
## 新显示页签里的按钮照样能返回；隐藏页签里的按钮仍然选不中。
## 结束后所有登记过的行部件一起失效（包括隐藏页签里的按钮）。
func input() -> int:
	_register_pending_buttons()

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

	_make_rows_inert()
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


## 把本轮要等的按钮全部登记成 id -> 多个 row。
## [br][br]
## 这里不按 [code]is_button_active()[/code] 预过滤：等待期间页签可能被切换，
## 预过滤会漏掉“等待开始后才变成可见”的按钮。真正选择时由 [method _choose] 逐 row 判定。
func _register_pending_buttons() -> void:
	_active_buttons.clear()
	var warned_ids: Dictionary = {}
	for entry in _pending_buttons:
		var id := int(entry["id"])
		var row: Variant = entry["row"]
		if row == null or not is_instance_valid(row):
			continue
		if not _active_buttons.has(id):
			_active_buttons[id] = [] as Array
		var rows: Array = _active_buttons[id]
		if rows.has(row):
			continue
		if not rows.is_empty() and not warned_ids.has(id):
			warned_ids[id] = true
			push_warning(
				"Era：按钮编号 %d 出现在多个块里，点它只会返回同一个编号；需要分别返回时请换编号"
				% id
			)
		rows.append(row)
	_pending_buttons.clear()


## 本轮结束：所有登记过的行部件一起失效（同一个 row 只调一次）。
## [br][br]
## 除了按钮所属的 row，还要带上 [member _active_grids] / [member _active_tab_blocks]：
## 顶层格子、页签块里隐藏页签的按钮不在当前页签的按钮表里，也要整块变灰。
func _make_rows_inert() -> void:
	var rows: Dictionary = {}
	for id in _active_buttons:
		var entries: Array = _active_buttons[id]
		for entry in entries:
			_add_inert_row(rows, entry)
	for grid in _active_grids:
		_add_inert_row(rows, grid)
	for block in _active_tab_blocks:
		_add_inert_row(rows, block)
	for key in rows:
		var row: Variant = rows[key]
		row.make_inert()
	_active_buttons.clear()
	_active_grids.clear()
	_active_tab_blocks.clear()


## 收集一个待失效的行部件；按实例 id 去重，保证同一个 row 只调一次 make_inert。
func _add_inert_row(rows: Dictionary, row: Variant) -> void:
	if row == null or not is_instance_valid(row):
		return
	rows[row.get_instance_id()] = row


## 只接受“这一轮”的按钮；旧按钮和旧编号会被忽略。
## [br][br]
## 同一编号可能被多个行部件登记（例如两个页签块里都有编号 7）：
## 逐个检查，第一个“这一轮真的可见”的 row 生效（没有 [code]is_button_active()[/code] 的 row 默认可见）。
func _choose(id: int) -> void:
	if not _input_active:
		return
	if not _active_buttons.has(id):
		return
	var rows: Array = _active_buttons[id]
	for row in rows:
		if row == null or not is_instance_valid(row):
			continue
		if row.has_method("is_button_active") and not bool(row.is_button_active(id)):
			continue
		_choice_made.emit(id)
		return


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
