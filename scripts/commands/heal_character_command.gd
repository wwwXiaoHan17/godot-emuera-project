class_name HealCharacterCommand
extends AbstractCommand
## 恢复角色生命（角色数据写一律走 Command）。

var character_id: StringName
var amount: int


func _init(id: StringName, value: int) -> void:
	character_id = id
	amount = value


func execute():
	var game := get_model(GameModel.NAME) as GameModel
	var character := game.find_character(character_id) if game != null else null
	if character == null:
		push_warning("HealCharacterCommand：找不到角色「%s」" % character_id)
		return
	var life := character.get_component(LifeComponent) as LifeComponent
	if life == null:
		push_warning("HealCharacterCommand：角色「%s」没有 LifeComponent" % character_id)
		return
	life.heal(amount)
