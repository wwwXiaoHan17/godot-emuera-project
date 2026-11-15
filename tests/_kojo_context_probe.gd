extends KojoBook
## 测试替身：口上执行期间从 KojoSystem / GameModel 读会话态，返回 extras["partner"]。

var speaker_at_call: Character
var player_at_call: Character
var target_at_call: Character
var extras_at_call: Dictionary = {}


func _build() -> void:
	register(&"probe", _probe)


func _probe() -> Variant:
	var kojo := EraArchitecture.instance.kojo_system
	var game := EraArchitecture.instance.game_model
	speaker_at_call = kojo.current_speaker
	player_at_call = game.player()
	target_at_call = game.current_target
	extras_at_call = kojo.current_extras.duplicate(true)
	return extras_at_call.get("partner", null)
