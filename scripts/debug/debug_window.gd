extends Window
## DEBUG 调试窗口。
##
## 这是 View/Controller。窗口是独立原生窗口，设置 [code]embed_subwindows = false[/code]，由 [DebugSystem] 创建。[br]
## 顶部一条状态栏 + 四个页签面板；读数据走 DebugSystem 与 [GameModel]，[br]
## 写数据由各面板直接调 [GameModel] 与角色组件的方法。
##
## 窗口自身的显隐/位置/置顶由 [DebugSystem] 管；本脚本只搭界面。

const PANELS := [
	{"title": "口上", "script": preload("res://scripts/debug/panels/debug_panel_kojo.gd")},
	{"title": "事件", "script": preload("res://scripts/debug/panels/debug_panel_events.gd")},
	{"title": "数值", "script": preload("res://scripts/debug/panels/debug_panel_state.gd")},
	{"title": "UI", "script": preload("res://scripts/debug/panels/debug_panel_ui.gd")},
]

var _tabs: TabContainer
var _status: Label
var _always_on_top: CheckButton



func _ready() -> void:
	title = "Era DEBUG"
	_build_ui()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.name = "Root"
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var header := HBoxContainer.new()
	root.add_child(header)
	_always_on_top = CheckButton.new()
	_always_on_top.text = "置顶"
	_always_on_top.button_pressed = always_on_top
	_always_on_top.toggled.connect(_on_always_on_top_toggled)
	header.add_child(_always_on_top)
	var hide_button := Button.new()
	hide_button.text = "隐藏（F12）"
	hide_button.pressed.connect(func() -> void: hide())
	header.add_child(hide_button)
	_status = Label.new()
	_status.text = "就绪"
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_status)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_tabs)
	for entry in PANELS:
		var script: GDScript = entry["script"]
		var panel: Control = script.new()
		panel.name = String(entry["title"])
		_tabs.add_child(panel)
		if panel.has_signal("status_changed"):
			panel.connect(&"status_changed", set_status)


## 设置窗口顶部状态栏的文字。
##
## [param text]： 要显示的文字。
##
## 四个面板的 [code]status_changed[/code] 信号都接到这里。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## window.set_status("就绪")
## [/codeblock]
func set_status(text: String) -> void:
	if _status != null:
		_status.text = text


func _on_always_on_top_toggled(pressed: bool) -> void:
	always_on_top = pressed


# ---------- 测试访问器 ----------

## 取窗口的页签容器，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var tabs: TabContainer = window.tabs()
## print(tabs.get_tab_count())
## [/codeblock]
func tabs() -> TabContainer:
	return _tabs


## 按序号取一个页签面板，供测试访问。
##
## [param index]： 页签序号，从 0 开始，依次是口上、事件、数值、UI。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var panel: Control = window.panel_at(0)
## [/codeblock]
##
## [color=red][i]✗Error: 序号越界或页签还没建好时返回 [code]null[/code]。[/i][/color]
func panel_at(index: int) -> Control:
	if _tabs == null or index < 0 or index >= _tabs.get_tab_count():
		return null
	return _tabs.get_child(index) as Control


## 取状态栏标签，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var status: Label = window.status_label()
## [/codeblock]
func status_label() -> Label:
	return _status


## 取置顶开关，供测试访问。
##
## [color=skyblue]✪ExampleCode：[/color]
## [codeblock]
## var window: Variant = preload("res://scripts/debug/debug_window.tscn").instantiate()
## add_child(window)
## var toggle: CheckButton = window.always_on_top_button()
## [/codeblock]
func always_on_top_button() -> CheckButton:
	return _always_on_top
