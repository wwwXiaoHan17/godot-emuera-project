@tool
extends EditorPlugin
## 把 .tscn 场景反向生成为 Era 链式 UI 代码的编辑器插件。
## 
## 在编辑器右侧挂一个常驻 Dock，拖入场景或点按钮选文件即可解析。

const PARSER_DOCK := preload("res://addons/era_tscn_parser/dock/parser_dock.tscn")

var _dock: Control


func _enter_tree() -> void:
	_dock = PARSER_DOCK.instantiate()
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, _dock)


func _exit_tree() -> void:
	remove_control_from_docks(_dock)
	_dock.queue_free()
	_dock = null
