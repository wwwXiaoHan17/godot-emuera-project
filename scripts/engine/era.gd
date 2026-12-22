extends Node
## 引擎入口。
## 
## 此类是自动加载单例。
## 
## 常驻壳 + 链式 builder + 输入等待 + 事件循环。
## 
## 内容脚本的写法：
## [codeblock]
## extends AbstractEraEvent
## 
## func run() -> GDScript:
##     var game := EraApp.game_model
##     var 女儿 := game.find_character(&"daughter")
##     var 生命 := 女儿.get_component(HealthComponent) as HealthComponent
## 
##     Era.show(Era.text("你醒了过来。"))
##     Era.show(Era.btn("起床", 0))
##     var picked: int = await Era.input()
## 
##     生命.hurt(10)
##     return null
## [/codeblock]
## 事件返回下一个事件的类时，引擎接着跑它。返回 [code]null[/code] 就结束。[br]
## 没有 goto，也不换场景。
## 
## UI 只有一套写法：链式 builder。每个 builder 的 [method AbstractEraNodeBuilder.build][br]
## 直接产出 Godot 节点，提交用 [method show]、[method screen] 或 [method flet]。

## 文字样式。具体颜色取自 [code]res://scripts/engine/ui/era_palette.tres[/code]。
enum Style { NORMAL, DIM, ACCENT, DANGER }

const PALETTE_PATH := "res://scripts/engine/ui/era_palette.tres"
const SCREEN_SCENE := preload("res://scripts/engine/ui/era_screen.tscn")
const ButtonScan := preload("res://scripts/engine/ui/era_button_scan.gd")

## 壳所在的画布层。
## 
## 比普通场景高，保证内容始终在游戏之上。
const LAYER_INDEX := 100

## 整个事件流程跑完时发出。校验场景和将来“回到标题”会用到。
signal flow_finished

signal _choice_made(id: int)
signal _key_pressed
## 冻结用的信号：永不发出。被中止的旧协程 await 在它上面，不再执行任何内容。
signal _frozen_run

## Era 链式 builder 的脚本。
## 
## 用 [code]preload + .new()[/code]，不依赖全局类缓存。
const AbstractEraNodeBuilder := preload("res://scripts/engine/ui/builders/era_node_builder.gd")
const EraTextBuilder := preload("res://scripts/engine/ui/builders/era_text_builder.gd")
const EraTextWaitBuilder := preload("res://scripts/engine/ui/builders/era_text_wait_builder.gd")
const EraButtonBuilder := preload("res://scripts/engine/ui/builders/era_button_builder.gd")
const EraToggleBuilder := preload("res://scripts/engine/ui/builders/era_toggle_builder.gd")
const EraCellBuilder := preload("res://scripts/engine/ui/builders/era_cell_builder.gd")
const EraRuleBuilder := preload("res://scripts/engine/ui/builders/era_rule_builder.gd")
const EraGapBuilder := preload("res://scripts/engine/ui/builders/era_gap_builder.gd")
const EraMapBuilder := preload("res://scripts/engine/ui/builders/era_map_builder.gd")
const EraHBoxBuilder := preload("res://scripts/engine/ui/builders/era_hbox_builder.gd")
const EraVBoxBuilder := preload("res://scripts/engine/ui/builders/era_vbox_builder.gd")
const EraGridBuilder := preload("res://scripts/engine/ui/builders/era_grid_builder.gd")
const EraMarginBuilder := preload("res://scripts/engine/ui/builders/era_margin_builder.gd")
const EraCenterBuilder := preload("res://scripts/engine/ui/builders/era_center_builder.gd")
const EraBoxBuilder := preload("res://scripts/engine/ui/builders/era_box_builder.gd")
const EraScrollBuilder := preload("res://scripts/engine/ui/builders/era_scroll_builder.gd")
const EraImageBuilder := preload("res://scripts/engine/ui/builders/era_image_builder.gd")
const EraPanelBuilder := preload("res://scripts/engine/ui/builders/era_panel_builder.gd")
const EraPanelsBuilder := preload("res://scripts/engine/ui/builders/era_panels_builder.gd")
const EraTabBuilder := preload("res://scripts/engine/ui/builders/era_tab_builder.gd")
const EraTabsBuilder := preload("res://scripts/engine/ui/builders/era_tabs_builder.gd")

var _palette: EraPalette
var _screen
var _layer: CanvasLayer
var _pending_buttons: Array[Dictionary] = []
## 本轮输入等待的按钮登记，以 id 为键，值为 Array。同一个编号可能被多个按钮各登记一次。
var _active_buttons: Dictionary = {}
## 还没用上的、本轮结束时该失效的节点，含动作按钮和选择项。
var _pending_inert: Array[Node] = []
## 本轮输入等待期间登记过、结束时该失效的节点。
var _active_inert: Array[Node] = []
var _input_active := false
var _waiting_key := false
## 中止标记。为 true 时新的 input() 和 wait_key() 永久挂起，旧流程冻结。[br]
## 由 [DebugSystem] 在接管屏幕前调用 [method abort_flow] 置位，调用 [method reset_abort] 清除。
var _aborted := false
## 事件流程链是否还在跑。它不等于“是否在等输入”。
var _flow_running := false
## 当前打开的浮动层，以实例 id 为键。
var _float_nodes: Dictionary = {}
## 开着模态的浮动层，以实例 id 为键。关掉一层就重算一次模态，不留粘滞标记。
var _modal_floats: Dictionary = {}


func _ready() -> void:
	_palette = load(PALETTE_PATH) as EraPalette
	set_process_unhandled_key_input(true)
	set_process_input(true)  # 鼠标点击也要能唤醒 wait_key

	_layer = CanvasLayer.new()
	_layer.name = "EraLayer"
	_layer.layer = LAYER_INDEX
	add_child(_layer)  # 挂在 Era 自己下面：自动加载的 _ready 里不能直接往 root 加子节点
	_screen = SCREEN_SCENE.instantiate()
	_layer.add_child(_screen)


# ---------- 链式 builder 工厂 ----------

## 文字行 builder。
## 
## [param text]： 要显示的文字，支持 BBCode。
## 
## [param style]： 整行文字颜色，取自调色板。
## 
## [param align]： 直接用 Godot 的 [enum HorizontalAlignment]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.text("你好"))
## [/codeblock]
func text(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> EraTextBuilder:
	return EraTextBuilder.new(text, _style_color(style), align)


## 等待文字行 builder。提交时先上屏这一行，再等任意键。
## 
## [param text]： 要显示的文字，支持 BBCode。
## 
## [param style]： 整行文字颜色，取自调色板。
## 
## [param align]： 直接用 Godot 的 [enum HorizontalAlignment]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await Era.screen([Era.text("行1"), Era.text_wait("行2，停一下"), Era.text("行3")])
## [/codeblock]
## 
## [color=yellow][i]⚠︎Warning： 只能用 [method screen] 提交，写进 [method show] 或容器会在调试期 assert 中断。[br]
## [method screen] 因此可能挂起，调用时必须写 await。[/i][/color]
func text_wait(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> EraTextWaitBuilder:
	return EraTextWaitBuilder.new(text, _style_color(style), align)


## 动作按钮 builder。
## 
## [param text]： 按钮文字，支持 BBCode。
## 
## [param id]： 按钮编号，[method input] 会返回这个值。
## 
## [param align]： 按钮文字的对齐方式。
## 
## [param hide_number]： 为 true 时按钮文字不带 [code][编号][/code] 前缀。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.btn("起床", 0))
## [/codeblock]
func btn(
	text: String,
	id: int,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
	hide_number: bool = false
) -> EraButtonBuilder:
	return EraButtonBuilder.new(text, id, align, hide_number)


## 选择项 builder。点击只切换自己，不会让 [method input] 返回。
## 
## [param text]： 选择项文字。
## 
## [param id]： 选择项编号。
## 
## [param selected]： 初始是否选中。
## 
## [param disabled]： 是否禁用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.grid(2).child(Era.toggle("选项", 1, true)))
## [/codeblock]
func toggle(text: String, id: int, selected: bool = false, disabled: bool = false) -> EraToggleBuilder:
	return EraToggleBuilder.new(text, id, selected, disabled)


## 纯文字格 builder，不可点、不带编号。
## 
## [param text]： 格子文字。
## 
## [param style]： 文字颜色，取自调色板。
## 
## [param align]： 对齐方式，直接用 [enum HorizontalAlignment]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.grid(2).child(Era.cell("姓名")))
## [/codeblock]
func cell(
	text: String,
	style: Era.Style = Style.NORMAL,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> EraCellBuilder:
	return EraCellBuilder.new(text, _style_color(style), align)


## 分割线 builder。重复次数按窗口宽度自己算。
## 
## [param char]： 用来重复的符号，默认 [code]╍[/code]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.rule("■"))
## [/codeblock]
func rule(char: String = "╍") -> EraRuleBuilder:
	return EraRuleBuilder.new(char)


## 空行 builder。
## 
## [param count]： 空行数量，默认 1。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.gap(2))
## [/codeblock]
func gap(count: int = 1) -> EraGapBuilder:
	return EraGapBuilder.new(count)


## eraTW 风格字符画 builder。行内半角数字会变成真按钮。
## 
## [param rows]： 每行一个字符串。
## 
## [param color_rows]： 每行一个逗号分隔的颜色标记。
## 
## [param default_color]： 没有指定颜色时的文字颜色。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var map: Variant = Era.show(Era.map(["01 02"], ["", ""]))
## [/codeblock]
func map(rows: Array, color_rows: Array, default_color: Color = Color(0.78, 0.78, 0.78)) -> EraMapBuilder:
	return EraMapBuilder.new(rows, color_rows, default_color)


## 横排段 builder。孩子从左到右排。
## 
## [param separation]： 段内孩子之间的间距，单位像素，默认 0。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.hbox(8).child(Era.cell("A")).child(Era.btn("B", 1)))
## [/codeblock]
func hbox(separation: int = 0) -> EraHBoxBuilder:
	return EraHBoxBuilder.new(separation)


## 竖排容器 builder。孩子从上到下排。
## 
## [param separation]： 孩子之间的间距，单位像素，默认 0。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.vbox(4).child(Era.text("第一行")).child(Era.text("第二行")))
## [/codeblock]
func vbox(separation: int = 0) -> EraVBoxBuilder:
	return EraVBoxBuilder.new(separation)


## 多列格子 builder。列宽由 [GridContainer] 自己分配。
## 
## [param columns]： 列数，默认 3，最小按 1 处理。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.grid(2).child(Era.btn("确定", 1)).child(Era.cell("说明")))
## [/codeblock]
func grid(columns: int = 3) -> EraGridBuilder:
	return EraGridBuilder.new(columns)


## 外边距容器 builder。
## 
## [param left]： 左边留白。
## 
## [param top]： 上边留白。
## 
## [param right]： 右边留白。
## 
## [param bottom]： 下边留白。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.margin(5, 5, 5, 5).child(Era.cell("内容")))
## [/codeblock]
func margin(left: int, top: int, right: int, bottom: int) -> EraMarginBuilder:
	return EraMarginBuilder.new(left, top, right, bottom)


## 居中容器 builder。孩子按自身尺寸居中摆放。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.center().child(Era.image(preload("res://assets/hoshino.png"))))
## [/codeblock]
func center() -> EraCenterBuilder:
	return EraCenterBuilder.new()


## 面板容器 builder。跟着父容器排，不自己定坐标。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.box().child(Era.cell("内容")))
## [/codeblock]
func box() -> EraBoxBuilder:
	return EraBoxBuilder.new()


## 滚动容器 builder。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.scroll().child(Era.vbox(4).child(Era.text("很长的一列"))))
## [/codeblock]
func scroll() -> EraScrollBuilder:
	return EraScrollBuilder.new()


## 图片 builder。
## 
## [param texture]： 要显示的贴图。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.image(preload("res://assets/hoshino.png")).max_size(64, 64))
## [/codeblock]
func image(texture: Texture2D) -> EraImageBuilder:
	return EraImageBuilder.new(texture)


## 单个绝对定位面板 builder，只能作为 [method panels] 的孩子。
## 
## [param x]： 面板左上角的横坐标。
## 
## [param y]： 面板左上角的纵坐标。
## 
## [param width]： 面板宽度。
## 
## [param height]： 面板高度。
## 
## [param rows]： 已经废弃，不参与任何计算。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.panels().child(Era.panel(0, 0, 200, 60).child(Era.cell("内容"))))
## [/codeblock]
## 
## [color=#98FB98][i]ⓘNotice：面板高度由内容撑出来。[param rows] 只留在签名里，不参与计算。[/i][/color]
func panel(x: int, y: int, width: int, height: int, rows: int = 0) -> EraPanelBuilder:
	return EraPanelBuilder.new(x, y, width, height, rows)


## 面板块 builder，产物是一块按绝对坐标摆放面板的画布。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.panels().child(Era.panel(0, 0, 200, 60).child(Era.cell("内容"))))
## [/codeblock]
func panels() -> EraPanelsBuilder:
	return EraPanelsBuilder.new()


## 单个页签 builder，只能作为 [method tabs] 的孩子。
## 
## [param title]： 页签标题。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.tabs().child(Era.tab("页签一").child(Era.text("内容"))))
## [/codeblock]
func tab(title: String) -> EraTabBuilder:
	return EraTabBuilder.new(title)


## 页签块 builder。整块高度由页签条加最高的页签内容撑出来。
## 
## [param rows]： 已经废弃，不参与任何计算。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.tabs().child(Era.tab("页签一").child(Era.text("内容"))))
## [/codeblock]
## 
## [color=#98FB98][i]ⓘNotice：[param rows] 只留在签名里，不参与计算。[/i][/color]
func tabs(rows: int = 0) -> EraTabsBuilder:
	return EraTabsBuilder.new(rows)


# ---------- 提交 ----------

## 单块提交。产物追加到文字流末尾，返回产物节点。
## 
## [param builder]： 要提交的 builder。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var row: Variant = Era.show(Era.text("你好"))
## Era.show(Era.grid(2).child(Era.btn("确定", 1)))
## [/codeblock]
## 
## [b]on_build 与属性回调[/b]：每个 builder 在自己的 [code]build()[/code] 结尾对自己的产物节点[br]
## 调 [code]apply_properties[/code]，任何层级都生效。回调执行时节点可能还没进场景树，[br]
## 回调里只改纯属性或保存节点引用。
## 
## [color=yellow][i]⚠︎Warning：[method text_wait] 必须用 [method screen] 提交，show 不会等键。[/i][/color]
func show(builder: AbstractEraNodeBuilder) -> Variant:
	if builder == null:
		return null
	if is_instance_of(builder, EraTextWaitBuilder):
		builder._mark_consumed()
		assert(false, "Era：text_wait 要用 await Era.screen(...) 提交（show 不等键）")
		return null
	return _commit(builder)


## 按序提交每个非 null 孩子，不清屏，之前的行还在。返回产物数组。
## 
## [param children]： 单个 builder，或 builder 数组。数组里的 null 会被跳过。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await Era.screen([Era.text("第一行"), Era.text_wait("停一下"), Era.text("第三行")])
## [/codeblock]
## 
## 含 [method text_wait] 时逐行等键，调用时必须写 [code]await[/code]。不含 wait 时 await 无害。
## 
## [color=yellow][i]⚠︎Warning： GDScript 不支持用户可变参数，所以只收单个 builder 或数组。[/i][/color]
func screen(children) -> Array:
	var products: Array = []
	if children == null:
		return products
	if is_instance_of(children, AbstractEraNodeBuilder):
		products.append(await _screen_one(children))
		return products
	if not (children is Array):
		assert(false, "Era：screen 收单个 builder 或 builder 数组")
		return products
	for child in children:
		if child == null:
			continue
		products.append(await _screen_one(child))
	return products


## 提交一个浮动层。浮动层在文字流之上，文字流不隐藏。
## 
## 浮动层里的按钮照常登记进本轮按钮表，参与 [method input]。
## 
## [param builder]： 要提交的 builder，产物会放进浮动层。
## 
## [param modal]： 为 [code]true[/code] 时只有浮动层里的按钮参与 [method input]，[br]
## 底下文字流的按钮本轮失效。适合电话通讯这种必须先处理完的弹窗。[br]
## 为 [code]false[/code] 时两边的按钮都参与。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var chat: Variant = Era.flet(build_chat_panel())
## var picked: int = await Era.input()
## Era.unflet(chat)
## [/codeblock]
## 
## [color=yellow][i]⚠︎Warning： 浮动层不参与 [method clear] 和 [method abort_flow]，[br]
## 要关掉它必须自己调 [method unflet]。[/i][/color]
func flet(builder: AbstractEraNodeBuilder, modal: bool = false) -> Variant:
	if builder == null:
		return null
	var product: Variant = builder.build()
	if product == null:
		return null
	_screen.show_float(product)
	_float_nodes[product.get_instance_id()] = product
	if modal:
		_modal_floats[product.get_instance_id()] = true
	_register_buttons(product)
	if _input_active:
		_register_live_buttons()
	return product


## 关掉一个浮动层。
## 
## [param handle]： 之前 [method flet] 返回的节点。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var handle: Variant = Era.flet(build_chat_panel())
## Era.unflet(handle)
## [/codeblock]
func unflet(handle: Variant) -> void:
	if handle == null or not is_instance_valid(handle):
		return
	_float_nodes.erase(handle.get_instance_id())
	_modal_floats.erase(handle.get_instance_id())
	_screen.hide_float(handle)


## 当前打开着几个浮动层，校验场景用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var count: int = Era.float_count()
## [/codeblock]
func float_count() -> int:
	return _float_nodes.size()


func _screen_one(builder: Variant) -> Variant:
	if not is_instance_of(builder, EraTextWaitBuilder):
		return show(builder)
	var product: Variant = _commit(builder)
	if product != null:
		await wait_key()
	return product


## 造节点、挂进文字流、登记按钮。不判断 builder 类型，提交入口各自判断。
func _commit(builder: AbstractEraNodeBuilder) -> Variant:
	var product: Variant = builder.build()
	if product == null:
		return null
	_screen.append_row(product)
	_register_buttons(product)
	return product


# ---------- 清屏与等待 ----------

## 清空屏幕，并丢弃所有还没用上的按钮。
## 
## 浮动层不受影响，要关掉浮动层请用 [method unflet]。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.clear()
## [/codeblock]
func clear() -> void:
	_screen.clear_rows()
	_pending_buttons.clear()
	_active_buttons.clear()
	_pending_inert.clear()


## 等玩家点动作按钮或按数字键，返回选中编号。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.show(Era.btn("起床", 0))
## var picked: int = await Era.input()
## [/codeblock]
## 
## 开始时把本轮所有按钮都登记下来，同一编号可能被多个按钮分别登记。[br]
## 真正选择时再逐个问按钮的 [code]is_button_active()[/code]。[br]
## 隐藏容器里的按钮、隐藏页签里的按钮都不可见，所以选不中。[br]
## 选择项 toggle 点击不会让它返回，只切换自己。[br]
## 结束后所有登记过的按钮一起失效。
## 
## [color=yellow][i]⚠︎Warning： 流程被 [method abort_flow] 中止后，本方法返回 [code]-1[/code]。[/i][/color]
func input() -> int:
	if _aborted:
		await _frozen_run      # 旧流程冻结：永不返回，也不再吃按键
		return -1
	_register_pending_buttons()
	for node in _pending_inert:
		_active_inert.append(node)
	_pending_inert.clear()

	_input_active = true
	var picked: Variant = await _choice_made
	_input_active = false
	if _aborted:
		return -1

	_make_rows_inert()
	return int(picked)


## 等任意键或鼠标左键点击。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## await Era.wait_key()
## [/codeblock]
func wait_key() -> void:
	if _aborted:
		await _frozen_run      # 旧流程冻结：永不返回
		return
	_waiting_key = true
	await _key_pressed
	_waiting_key = false


# ---------- 事件循环 ----------

## 启动第一个事件。
## 
## [param event_script]： 第一个事件的脚本，直接写事件的类名。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.start(TitleEvent)
## [/codeblock]
## 
## 之后由每个事件 [code]run()[/code] 函数的返回值接力。返回下一个事件的类就接着跑，[code]return null[/code] 则停止接力。[br]
## 会先等壳完成一次排版。
## 
## [color=yellow][i]⚠︎Warning： 事件脚本必须继承 [abstract_era_event] 一类，缺少 [code]run()[/code] 会在运行时报错。[/i][/color]
func start(event_script: GDScript) -> void:
	var guard := 0
	while _screen == null or _screen.text_width() <= 0.0:
		await get_tree().process_frame
		guard += 1
		if guard > 30:
			push_warning("Era：等壳排版超过 30 帧，按当前值继续")
			break
	_aborted = false
	_run_flow(event_script)


## 中止当前事件流程。
## 
## 正在等待的 [method input] / [method wait_key] 立刻返回，[method input] 返回 [code]-1[/code]，流程链不再接力。[br]
## 之后新的等待会永久挂起，旧流程彻底冻结。协程保留到退出，不再执行，也不再吃按键。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.abort_flow()
## Era.clear()
## await EraApp.game_model.find_character(&"Asuna").get_component(AbstractKojoComponent).kojo_function_morning()
## [/codeblock]
## 
## 由调试系统在接管屏幕前调用。本方法不清屏，不碰 Model，也不动浮动层。
## 
## [color=yellow][i]⚠︎Warning： 被冻结的旧协程不会被唤醒，调用前确认旧流程可以永久结束。[/i][/color]
func abort_flow() -> void:
	if _aborted:
		return
	_aborted = true
	_input_active = false
	_waiting_key = false
	_make_rows_inert()
	_choice_made.emit(-1)
	_key_pressed.emit()


## 清除中止标记，让接下来的 [method input] / [method wait_key] 正常工作。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## Era.abort_flow()
## Era.reset_abort()
## await Era.wait_key()
## [/codeblock]
## 
## 调试口上这类“不走 [method start] 的内容”需要先调它。[br]
## 已经被冻结的旧协程不会被唤醒。
## 
## [color=yellow][i]⚠︎Warning： 本方法只清标记，不会恢复已经冻结的旧协程。[/i][/color]
func reset_abort() -> void:
	_aborted = false


## 是否有事件流程链在跑，含正停在等待输入。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var is_running := Era.is_flow_running()
## [/codeblock]
func is_flow_running() -> bool:
	return _flow_running


## 挂载一个特殊页面。页面是 [code].tscn[/code]，根脚本继承 [code]EraScreenPage[/code]。
## 
## [param scene]： 页面场景。
## 
## [param page_data]： 在页面进入场景树之前交给页面的 [code]configure()[/code]。页面不读取全局状态，只使用这里传入的数据。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var page_scene: PackedScene = load("res://path/to/your_page.tscn")
## var result: Variant = await Era.show_screen(page_scene, {"mode": "new_game"})
## [/codeblock]
## 
## 页面发 [code]finished(result)[/code] 后拿掉并把 result 返回。[br]
## 全程不换场景；页面拿掉后文字流和历史都还在。
## 
## [color=yellow][i]⚠︎Warning： 页面根脚本必须继承 [code]EraScreenPage[/code] 并发出 [code]finished[/code] 信号。[/i][/color]
func show_screen(scene: PackedScene, page_data: Dictionary = {}) -> Variant:
	var page: Variant = scene.instantiate()
	if page.has_method("configure"):
		page.configure(page_data)
	_screen.show_page(page)
	var result: Variant = await page.finished
	_screen.hide_page(page)
	return result


## 当前屏幕行数，校验场景用。
## 
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var line_count := Era.row_count()
## [/codeblock]
func row_count() -> int:
	return _screen.row_count()


# ---------- 内部 ----------

func _run_flow(first_script: GDScript) -> void:
	_flow_running = true
	var next_script: GDScript = first_script
	while next_script != null:
		var event: Variant = next_script.new()
		var result: Variant = await event.run()
		if _aborted:
			break
		next_script = _resolve_next_event(result)
	_flow_running = false
	flow_finished.emit()


## 事件返回值的解释。返回 [GDScript] 就接着跑它，[code]null[/code] 结束流程。[br]
## 别的类型会 push_error 并结束流程，坏返回值不会让引擎崩溃。
func _resolve_next_event(result: Variant) -> GDScript:
	if result == null:
		return null
	if result is GDScript:
		return result
	push_error("Era：事件 run() 只能返回下一个事件的类或 null，收到别的类型，流程结束")
	return null


## 把一棵子树里的动作按钮登记进本轮按钮表。
## 
## [param product]： builder 的产物节点。
func _register_buttons(product: Node) -> void:
	for button in ButtonScan.collect_buttons(product):
		_pending_buttons.append({"id": int(button.era_button_id()), "row": button})
		_pending_inert.append(button)
		if button.has_signal("picked") and not button.picked.is_connected(_on_button_picked):
			button.picked.connect(_on_button_picked)
	for toggle in ButtonScan.collect_toggles(product):
		_pending_inert.append(toggle)


## 把本轮要等的按钮全部登记下来，以 id 为键，值为多个按钮。
## 
## 这里不按 [code]is_button_active()[/code] 预过滤：等待期间页签可能被切换，[br]
## 预过滤会漏掉“等待开始后才变成可见”的按钮。真正选择时由 [method _choose] 逐个判定。[br]
## 模态浮动层开着时，浮动层外面的按钮记成 blocked。
func _register_pending_buttons() -> void:
	_active_buttons.clear()
	var warned_ids: Dictionary = {}
	for entry in _pending_buttons:
		var id := int(entry["id"])
		var row: Variant = entry["row"]
		if row == null or not is_instance_valid(row):
			continue
		if _active_buttons.has(id) and not (_active_buttons[id] as Array).is_empty() and not warned_ids.has(id):
			warned_ids[id] = true
			push_warning(
				"Era：按钮编号 %d 出现在多个块里，点它只会返回同一个编号；需要分别返回时请换编号"
				% id
			)
		_append_active(id, row)
	_pending_buttons.clear()


## 把一个按钮挂进本轮按钮表，同编号同节点只挂一次。
## 
## [param id]： 按钮编号。
## 
## [param row]： 按钮节点。
func _append_active(id: int, row: Node) -> void:
	if not _active_buttons.has(id):
		_active_buttons[id] = [] as Array
	var rows: Array = _active_buttons[id]
	for existing in rows:
		if existing["row"] == row:
			return
	rows.append({"row": row, "blocked": _has_modal_float() and not _is_in_float(row)})


## 等待输入期间新提交的按钮直接进本轮按钮表，不用等下一轮 [method input]。
func _register_live_buttons() -> void:
	for entry in _pending_buttons:
		var row: Variant = entry["row"]
		if row == null or not is_instance_valid(row):
			continue
		_append_active(int(entry["id"]), row)
	_pending_buttons.clear()
	for node in _pending_inert:
		_active_inert.append(node)
	_pending_inert.clear()


## 现在有没有开着模态浮动层。
func _has_modal_float() -> bool:
	return not _modal_floats.is_empty()


## 这个节点是不是在某个浮动层里。
func _is_in_float(node: Node) -> bool:
	var current: Node = node
	while current != null:
		if _float_nodes.has(current.get_instance_id()):
			return true
		current = current.get_parent()
	return false


## 本轮结束，所有登记过的按钮一起失效。按实例 id 去重，同一个按钮只调一次.
func _make_rows_inert() -> void:
	var rows: Dictionary = {}
	for node in _active_inert:
		_add_inert_row(rows, node)
	for node in _pending_inert:
		_add_inert_row(rows, node)
	for key in rows:
		var row: Variant = rows[key]
		if row.has_method("make_inert"):
			row.make_inert()
	_active_inert.clear()
	_pending_inert.clear()
	_active_buttons.clear()


## 收集一个待失效的节点。按实例 id 去重，保证同一个节点只调一次 make_inert。
func _add_inert_row(rows: Dictionary, node: Variant) -> void:
	if node == null or not is_instance_valid(node):
		return
	rows[node.get_instance_id()] = node


## 只接受“这一轮”的按钮。旧按钮和旧编号会被忽略。
## 
## 同一编号可能被多个按钮登记，例如两个页签块里都有编号 7。[br]
## 逐个检查，第一个“这一轮真的可见、也没被模态挡掉”的按钮生效。
func _choose(id: int) -> void:
	if not _input_active:
		return
	if not _active_buttons.has(id):
		return
	var rows: Array = _active_buttons[id]
	for entry in rows:
		var row: Variant = entry["row"]
		if row == null or not is_instance_valid(row):
			continue
		if bool(entry["blocked"]):
			continue
		if row.has_method("is_button_active") and not bool(row.is_button_active(id)):
			continue
		_choice_made.emit(id)
		return


## 按钮行部件的 [signal picked] 落到这里，按本轮登记决定要不要让 [method input] 返回。
func _on_button_picked(id: int) -> void:
	_choose(id)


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
## 
## 用 [code]_input[/code] 而不是 [code]_unhandled_input[/code]：背景 ColorRect 会把点击吃掉，等不到 unhandled。
func _input(event: InputEvent) -> void:
	if not _waiting_key:
		return
	if not (event is InputEventMouseButton):
		return
	var mouse := event as InputEventMouseButton
	if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		_resolve_key()


## 模拟“按了一个键”或“点了一下”，校验场景也直接调它。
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
