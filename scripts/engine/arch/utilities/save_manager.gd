class_name SaveManager
extends RefCounted
## SaveManager, JSON 存档读写（兼容门面，静态工具）
##
## S3 起读写逻辑迁入 [SaveUtility]（QFramework Utility 层，挂在 [EraArchitecture] 上，
## 全局 [code]EraArchitecture.instance.get_utility(SaveUtility.NAME)[/code]）；本类保留旧静态 API
## 作门面，内部转调 Utility。新代码请用 Utility / Command：
## [codeblock]
## await EraArchitecture.instance.send_command(SaveGameCommand.new(1))
## await EraArchitecture.instance.send_command(LoadGameCommand.new(1))
## [/codeblock]
## [br][br]
## 存档落在 [code]user://save_slot<N>.json[/code]，内容（schema 与旧档一致）：
## [codeblock]
## { "save_version": 1, "min_supported": 1, "day": 5,
##   "flags": {"gold": 3}, "protagonist_id": "player",
##   "book": CharacterBook.to_save_dict() }
## [/codeblock]
## 读档带版本门禁（过旧拒载并返回错误文案）与宽容读取（缺失补默认、未知键
## push_warning 汇总）；组件可实现可选钩子 [code]on_load_fixup(old_version)[/code]
## 完成存档迁移（未实现则不调用）。

## 当前存档版本（转引 [SaveUtility.SAVE_VERSION]）。
const SAVE_VERSION := SaveUtility.SAVE_VERSION
## 引擎最低支持载入的存档版本（转引 [SaveUtility.MIN_SUPPORTED]）。
const MIN_SUPPORTED := SaveUtility.MIN_SUPPORTED
## 存档顶层已知键（转引 [SaveUtility.KNOWN_KEYS]）。
const KNOWN_KEYS := SaveUtility.KNOWN_KEYS


## 存档槽位文件路径。
static func slot_path(slot: int) -> String:
	return SaveUtility.slot_path(slot)


## 写存档（旧签名）；返回 [code]{ok: bool, path: String, error: String}[/code]。
## 传快照（模型侧 [code]game.to_snapshot()[/code]；状态真源是 GameModel，
## 事件里经 [code]EraArchitecture.instance.game_model[/code] 取）：
## [codeblock]
## SaveManager.save_to(1, game.to_snapshot())
## [/codeblock]
static func save_to(slot: int, state: GameSnapshot) -> Dictionary:
	var util := _utility()
	if util == null:
		return {"ok": false, "path": slot_path(slot), "error": "架构层未挂载（EraArchitecture.instance 为空），无法存档"}
	return util.save_snapshot(slot, state)


## 读存档（旧签名）；返回 [code]{ok: bool, state: GameSnapshot, error: String, warnings: Array[String]}[/code]。
## 失败时 ok=false 且 error 带中文文案；成功时 warnings 汇总宽容读取警告。
## 返回的 state 是全新实例，**不回灌模型**；要直接回灌用
## [code]EraArchitecture.instance.get_utility(SaveUtility.NAME).load_into_model(slot, game)[/code]
## 或 [code]await EraArchitecture.instance.send_command(LoadGameCommand.new(slot))[/code]。
## [codeblock]
## var result := SaveManager.load_from(1)
## if result.ok: Era.set_character_book(result.state.character_book)
## [/codeblock]
static func load_from(slot: int) -> Dictionary:
	var util := _utility()
	if util == null:
		var no_warnings: Array[String] = []
		return {"ok": false, "state": null, "error": "架构层未挂载（EraArchitecture.instance 为空），无法读档", "warnings": no_warnings}
	return util.load_snapshot(slot)


static func _utility() -> SaveUtility:
	if EraArchitecture.instance == null:
		return null
	return EraArchitecture.instance.get_utility(SaveUtility.NAME) as SaveUtility
