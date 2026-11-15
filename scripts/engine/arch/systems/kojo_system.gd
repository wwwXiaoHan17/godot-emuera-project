class_name KojoSystem
extends AbstractSystem
## KojoSystem, 口上调度（QFramework System 层）
##
## 找角色的 [KojoComponent] → [code]book.get_event[/code] → 启用校验 → 计数 →
## 设置一次口上的会话态（[member current_speaker] / [member current_extras]）→
## TARGET 联动（口上执行期间 [code]GameModel.current_target == speaker[/code]，
## 结束后恢复）→ [code]await[/code] 口上函数（无参）→ 恢复会话态。
## [br][br]
## 口上函数从 QF 层 pull：
## [codeblock]
## func _morning() -> Variant:
##     var kojo := EraArchitecture.instance.kojo_system
##     var game := EraArchitecture.instance.game_model
##     Era.print("早上好，%s。" % kojo.current_speaker.name_for(game.player()))
##     return null
## [/codeblock]
## [method play] 是协程（内部 [code]await[/code] 口上函数，口上里可以等键 / 等按钮），
## 调用点必须写 [code]await[/code]。

## QF System 注册名。
const NAME: String = "KojoSystem"

## 本次口上的说话人（只在 [method play] 执行期间有值）。
var current_speaker: Character

## 本次口上的临时数据（只在 [method play] 执行期间有值；调用者 extras 的深拷贝）。
var current_extras: Dictionary = {}


func get_system_name() -> String:
	return NAME


func init() -> void:
	pass


## 播放一段口上：查书 / 校验 / 计数 / 设置会话态 + TARGET 联动 / 等待口上函数 / 恢复现场。
## 任何一步不满足都 [code]push_warning[/code] 并返回 [code]null[/code]（文案与旧
## [method Era.kojo] 逐字一致）。协程：调用点必须 [code]await[/code]。
func play(speaker: Character, event_name: StringName, extras: Dictionary = {}) -> Variant:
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
	var game := get_model(GameModel.NAME) as GameModel
	# 保存旧现场，口上结束后原样恢复（当前没有嵌套口上；以后需要嵌套再上栈）。
	var previous_speaker := current_speaker
	var previous_extras := current_extras
	var previous_target: Character = game.current_target if game != null else null

	current_speaker = speaker
	current_extras = extras.duplicate(true)
	if game != null:
		game.set_target(speaker)

	var result: Variant = await callable.call()

	if game != null:
		game.set_target(previous_target)
	current_extras = previous_extras
	current_speaker = previous_speaker
	return result
