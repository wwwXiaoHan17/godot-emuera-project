class_name PlayKojoCommand
extends AbstractCommand
## 播放一段口上 + TARGET 联动（口上期间 current_target == speaker，结束后恢复）。
## System 只管调度与会话态，不写 Model；TARGET 的写在这里。

var speaker: Character
var event_name: StringName
var extras: Dictionary


func _init(kojo_speaker: Character, kojo_event: StringName, kojo_extras: Dictionary = {}) -> void:
	speaker = kojo_speaker
	event_name = kojo_event
	extras = kojo_extras


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var kojo := get_system(KojoSystem.NAME) as KojoSystem
	if kojo == null:
		push_warning("PlayKojoCommand：KojoSystem 没注册")
		return null
	var previous_target: Character = game.current_target if game != null else null
	if game != null:
		game.set_target(speaker)
	var result: Variant = await kojo.play(speaker, event_name, extras)
	if game != null:
		game.set_target(previous_target)
	return result
