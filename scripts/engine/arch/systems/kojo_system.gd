class_name KojoSystem
extends AbstractSystem
## KojoSystem, 口上调度（QFramework System 层）
##
## 原 [method Era.kojo] 的调度体迁入（行为与警告文案逐字不变）：
## 找角色的 [KojoComponent] → [code]book.get_event[/code] → 启用校验 → 计数 →
## 填 [KojoContext]（speaker / player / extras）→ TARGET 联动（口上执行期间
## [code]Era.target == speaker[/code]，结束后恢复）→ [code]await[/code] 口上函数。
## [method Era.kojo] 保留为薄门面转调这里。
## [br][br]
## [method play] 是协程（内部 [code]await[/code] 口上函数，口上里可以等键 / 等按钮），
## 调用点必须写 [code]await[/code]。


## QF System 注册名。
const NAME: String = "KojoSystem"


func get_system_name() -> String:
	return NAME


func init() -> void:
	pass


## 播放一段口上：查书 / 校验 / 计数 / TARGET 联动 / 等待口上函数执行完。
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
	var context := KojoContext.new()
	context.speaker = speaker
	# 听者（主角）从架构层的 GameModel 取，与 Era._protagonist() 同一条读取路径。
	var game := get_model(GameModel.NAME) as GameModel
	if game != null and game.character_book != null:
		context.player = game.character_book.find(game.character_book.protagonist_id)
	context.extras = extras.duplicate(true)
	# 口上执行期间保证 Era.target == speaker；结束后恢复调用前的 target。
	var previous_target := Era.target
	Era.target = speaker
	var result: Variant = await callable.call(context)
	Era.target = previous_target
	return result
